import { authPayload } from "@/lib/server/auth-payload";
import { NextRequest } from "next/server";
import { api, problem, sessionReply, upstreamFailure } from "@/lib/server/khotwa";

export async function POST(request: NextRequest) {
  const payload = await authPayload(request);
  if (payload instanceof Response) return payload;
  const { email, password, ...extra } = payload as Record<string, unknown>;
  if (Object.keys(extra).length || typeof email !== "string" || email.trim().length > 254 ||
      !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim()) || typeof password !== "string" ||
      password.length < 12 || password.length > 128) return problem(400, "INVALID_REQUEST");
  try {
    const result = await api("/v1/auth/login", { method: "POST", data: { email: email.trim(), password } });
    if (result.status === 200) return sessionReply(request, result.data);
    if (result.status === 403 && result.data?.error?.code === "EMAIL_VERIFICATION_REQUIRED")
      return problem(403, "EMAIL_VERIFICATION_REQUIRED");
    if (result.status === 401) return problem(401, "INVALID_CREDENTIALS");
    if (result.status === 400) return problem(400, "INVALID_REQUEST");
    return upstreamFailure(result.status);
  } catch { return problem(503, "SERVICE_UNAVAILABLE"); }
}
