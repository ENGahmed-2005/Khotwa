import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { createServer } from "node:http";

const origin = "http://127.0.0.1:3061";
const fakeToken = "T".repeat(43);
const mockUser = { id: "fixture-user", email: "specialist@example.test", role: "specialist" };
const expected = { id: "00000000-0000-4000-8000-000000000001", kind: "student", revision: 1, data: { studentCode: "ST-A1B2C3D4", grade: "2", reasonForReferral: "Fixture text not needed by lists" } };
let live = false;
let calls = 0;
let pendingCalls = 0;
const upstream = createServer(async (req, res) => {
  const route = new URL(req.url, "http://127.0.0.1");
  const send = (code, body) => { res.writeHead(code, { "Content-Type": "application/json" }); res.end(body === undefined ? undefined : JSON.stringify(body)) };
  if (route.pathname === "/v1/auth/login" && req.method === "POST") {
    calls++;
    let raw = "";
    for await (const part of req) raw += part;
    const input = JSON.parse(raw);
    if (input.email === "pending@example.test") { pendingCalls++; return send(403, { error: { code: "EMAIL_VERIFICATION_REQUIRED" } }); }
    if (input.email !== mockUser.email || input.password !== "MockPassword-123!") return send(401, {});
    live = true;
    return send(200, { token: fakeToken, expiresAt: new Date(Date.now() + 60_000).toISOString(), user: mockUser });
  }
  if (!live || req.headers.authorization !== "Bearer " + fakeToken) return send(401, {});
  if (route.pathname === "/v1/auth/me") return send(200, { user: mockUser });
  if (route.pathname === "/v1/records" && route.searchParams.get("kind") === "student") return send(200, { records: [expected] });
  if (route.pathname === "/v1/records" && route.searchParams.get("kind") === "plan") {
    const plan = { ...expected, id: "00000000-0000-4000-8000-000000000002", kind:"plan", data: {studentId:expected.id, status:"draft", note:"omit this"} };
    return send(200, {records:[plan, {...plan, deletedAt:"2026-12-01"}, {...plan, id:"bad-id"}]});
  }
  if (route.pathname === "/v1/auth/logout" && req.method === "POST") { live = false; return send(204); }
  return send(404, {});
});
await new Promise((resolve,reject) => { upstream.once("error", reject); upstream.listen(0,"127.0.0.1",resolve); });
const next = spawn(process.execPath, ["node_modules/next/dist/bin/next", "start", "--hostname", "127.0.0.1", "--port", "3061"], {
  cwd: process.cwd(), windowsHide: true, stdio: "inherit",
  env: { ...process.env, KHOTWA_API_BASE_URL: "http://127.0.0.1:" + upstream.address().port, KHOTWA_WEB_ORIGINS: origin, NEXT_TELEMETRY_DISABLED: "1" },
});
try {
  let ready = false;
  for (let i = 0; i < 30; i++) {
    if (next.exitCode !== null) break;
    try { ready = (await fetch(origin + "/")).ok; } catch {}
    if (ready) break;
    await new Promise(resolve => setTimeout(resolve, 350));
  }
  assert(ready, "build or local server not ready");
  const req = (path, opts = {}) => fetch(origin + path, opts);
  const signIn = (email, sourceOrigin = origin) => req("/api/auth/login", {
    method: "POST", headers: { Origin: sourceOrigin, "Content-Type": "application/json" },
    body: JSON.stringify({ email, password: "MockPassword-123!" }),
  });
  assert.equal((await req("/api/records?kind=student")).status, 401);
  assert.equal((await signIn(mockUser.email, "http://127.0.0.1:3062")).status, 403);
  assert.equal(calls, 0);
  assert.equal((await signIn("wrong@example.test")).status, 401);
  const pending = await signIn("pending@example.test");
  assert.equal(pending.status, 403);
  assert.equal((await pending.json()).error.code, "EMAIL_VERIFICATION_REQUIRED");
  assert.equal(pendingCalls, 1);
  const signedIn = await signIn(mockUser.email);
  assert.equal(signedIn.status, 200);
  assert.deepEqual(await signedIn.json(), { user: mockUser });
  const setCookie = signedIn.headers.get("set-cookie");
  assert.match(setCookie, /httponly/i);
  assert.match(setCookie, /samesite=strict/i);
  const Cookie = setCookie.split(";")[0];
  assert.deepEqual(await (await req("/api/auth/me", { headers: { Cookie } })).json(), { user: mockUser });
  const students = await req("/api/records?kind=student", { headers: { Cookie } });
  assert.equal(students.headers.get("cache-control"), "no-store");
  const result = await students.json();
  assert.equal(result.records[0].id, expected.id);
  assert.deepEqual(result.records[0].data, { studentCode: "ST-A1B2C3D4" });
  assert.equal((await req("/api/records?kind=staff", { headers: { Cookie } })).status, 400);
  const plans = await req("/api/records?kind=plan", { headers: { Cookie } });
  assert.equal(plans.headers.get("cache-control"),"no-store");
  assert.deepEqual((await plans.json()).records, [{
    id:"00000000-0000-4000-8000-000000000002",kind:"plan",revision:1,
    data:{studentId:expected.id,status:"draft"}
  }]);
  const workspace = await req("/workspace/assessments/initial");
  assert.equal(workspace.status,200);
  assert.match(await workspace.text(),/src="\/assets\/index-.*?\.js"/);
  const logout = await req("/api/auth/logout", { method: "POST", headers: { Cookie, Origin: origin } });
  assert.equal(logout.status, 204);
  assert.equal((await req("/api/auth/me", { headers: { Cookie } })).status, 401);
  console.log("Local fixture OK: rejected anonymous and wrong-origin requests; invalid/pending/successful login; HttpOnly cookie; authenticated list; logout.");
} finally {
  next.kill();
  upstream.closeAllConnections();
  await new Promise(resolve => upstream.close(resolve));
}
