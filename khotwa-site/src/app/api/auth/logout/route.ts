import { NextRequest, NextResponse } from "next/server";
import { api, cookieOptions, problem, sessionOf, upstreamFailure, validOrigin } from "@/lib/server/khotwa";

export async function POST(request: NextRequest) {
  if (!validOrigin(request)) return problem(403, "ORIGIN_NOT_ALLOWED");
  const token = sessionOf(request);
  if (token) {
    try {
      const result = await api("/v1/auth/logout", { method: "POST", token });
      if (result.status !== 204 && result.status !== 401) return upstreamFailure(result.status);
    } catch { return problem(503, "SERVICE_UNAVAILABLE"); }
  }
  const reply = new NextResponse(null, { status: 204, headers: { "Cache-Control": "no-store" } });
  const { name, ...options } = cookieOptions(request);
  reply.cookies.set(name, "", { ...options, expires: new Date(0) });
  return reply;
}
