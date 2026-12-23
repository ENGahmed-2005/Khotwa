import { NextRequest } from "next/server";
import { api, problem, publicUser, response, sessionOf, upstreamFailure } from "@/lib/server/khotwa";

export async function GET(request: NextRequest) {
  const token = sessionOf(request);
  if (!token) return problem(401, "UNAUTHORIZED");
  try {
    const result = await api("/v1/auth/me", { token });
    if (result.status !== 200) return upstreamFailure(result.status);
    const user = publicUser(result.data?.user);
    return user ? response({ user }) : problem(502, "UPSTREAM_RESPONSE");
  } catch { return problem(503, "SERVICE_UNAVAILABLE"); }
}
