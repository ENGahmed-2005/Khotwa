import "server-only";
import axios from "axios";
import { NextRequest, NextResponse } from "next/server";

const localOrigins = ["http://127.0.0.1:3000", "http://127.0.0.1:5190"];
const loopback = new Set(["127.0.0.1", "localhost", "[::1]"]);
export const allowedKinds = new Set(["student", "assessment", "initialAssessment", "plan", "session", "activity"]);
type Endpoint = "/v1/auth/register" | "/v1/auth/email-verification/confirm" | "/v1/auth/email-verification/resend" | "/v1/auth/password-reset/request" | "/v1/auth/password-reset/confirm" | "/v1/auth/login" | "/v1/auth/me" | "/v1/auth/logout" | "/v1/records";
const bearer = /^[A-Za-z0-9_-]{43}$/;

export function response(data: unknown, status = 200) {
  return NextResponse.json(data, { status, headers: { "Cache-Control": "no-store", Vary: "Cookie" } });
}
export function problem(status: number, code: string) {
  return response({ error: { code } }, status);
}
export function validOrigin(request: NextRequest) {
  const origin = request.headers.get("origin");
  const deployedHosts = [process.env.VERCEL_PROJECT_PRODUCTION_URL, process.env.VERCEL_URL]
    .filter(Boolean).map(host => "https://" + host);
  if (process.env.RENDER_EXTERNAL_URL) deployedHosts.push(new URL(process.env.RENDER_EXTERNAL_URL).origin);
  const hosts = process.env.KHOTWA_WEB_ORIGINS?.split(",").map(x => x.trim())
    ?? (deployedHosts.length ? deployedHosts : localOrigins);
  return !!origin && hosts.includes(origin);
}
export function cookieOptions(request: NextRequest) {
  // Loopback is for local dev only; HTTPS is required for an externally hosted web origin.
  const secure = !loopback.has(request.nextUrl.hostname) || request.nextUrl.protocol === "https:";
  return { secure, name: secure ? "__Host-khotwa_session" : "khotwa_local_session", httpOnly: true, sameSite: "strict" as const, path: "/" };
}
export function sessionOf(request: NextRequest) {
  const value = request.cookies.get(cookieOptions(request).name)?.value ?? "";
  return bearer.test(value) ? value : null;
}
export function sessionReply(request: NextRequest, session: unknown) {
  if (!session || typeof session !== "object") return problem(502, "UPSTREAM_RESPONSE");
  const value = session as { token?: unknown; expiresAt?: unknown; user?: unknown };
  const expires = typeof value.expiresAt === "string" ? new Date(value.expiresAt) : new Date(0);
  const user = publicUser(value.user);
  if (typeof value.token !== "string" || !bearer.test(value.token) || !(expires.getTime() > Date.now()) || !user)
    return problem(502, "UPSTREAM_RESPONSE");
  const reply = response({ user });
  const { name, ...options } = cookieOptions(request);
  reply.cookies.set(name, value.token, { ...options, expires: new Date(Math.min(expires.getTime(), Date.now() + 7 * 86_400_000)) });
  return reply;
}
export function publicUser(user: unknown) {
  if (!user || typeof user !== "object") return null;
  const { id, email, role } = user as Record<string, unknown>;
  return typeof id === "string" && typeof email === "string" && typeof role === "string" ? { id, email, role } : null;
}

export async function api(path: Endpoint, options: { method?: "GET" | "POST"; token?: string; data?: unknown; kind?: string } = {}) {
  const target = new URL(process.env.KHOTWA_API_BASE_URL || "https://khotwa-api-staging-p4le.onrender.com");
  if ((target.protocol !== "https:" && !(target.protocol === "http:" && loopback.has(target.hostname))) || target.username || target.password)
    throw new Error("Invalid configured API URL");
  return axios.request({
    url: new URL(path, target).href, method: options.method ?? "GET", data: options.data,
    params: options.kind ? { kind: options.kind } : undefined,
    headers: { Accept: "application/json", ...(options.token ? { Authorization: "Bearer " + options.token } : {}) },
    timeout: 55_000, maxRedirects: 0, maxContentLength: 4 * 1024 * 1024, validateStatus: () => true,
  });
}

export function upstreamFailure(status: number) {
  if (status === 401) return problem(401, "UNAUTHORIZED");
  if (status === 403) return problem(403, "FORBIDDEN");
  if (status === 429) return problem(429, "RATE_LIMITED");
  return problem(503, "SERVICE_UNAVAILABLE");
}
