import "server-only";
import { NextRequest, NextResponse } from "next/server";
import { authPayload } from "./auth-payload";
import { api, cookieOptions, problem, response, sessionReply, upstreamFailure } from "./khotwa";

const fields = {
  register: ["email", "password"],
  "email-verification/confirm": ["email", "password", "token"],
  "email-verification/resend": ["email", "password"],
  "password-reset/request": ["email"],
  "password-reset/confirm": ["token", "password"],
} as const;

export function accountAction(action: keyof typeof fields) {
  return async function POST(request: NextRequest) {
    const payload = await authPayload(request);
    if (payload instanceof Response) return payload;
    const keys = fields[action];
    const invalid = () => problem(400, "INVALID_REQUEST");
    if (Object.keys(payload).length !== keys.length) return invalid();
    const data: Record<string, string> = {};
    for (const key of keys) {
      const raw = payload[key];
      if (typeof raw !== "string") return invalid();
      const value = key === "password" ? raw : raw.trim();
      if (key === "email" && (value.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value))) return invalid();
      if (key === "password" && (value.length < 12 || value.length > 128)) return invalid();
      if (key === "token" && !/^[A-Za-z0-9_-]{43}$/.test(value)) return invalid();
      data[key] = value;
    }
    // Do not send registration to an unverified legacy server that could create an active account.
    if (action === "register" && process.env.KHOTWA_REGISTRATION_MODE !== "verified-only")
      return problem(503, "EMAIL_VERIFICATION_UNAVAILABLE");
    try {
      const result = await api(`/v1/auth/${action}`, { method: "POST", data });
      const { status } = result;
      if (action === "register") {
        if (status === 201) return problem(502, "EMAIL_VERIFICATION_REQUIRED");
        if (status === 503) return problem(503, "EMAIL_VERIFICATION_UNAVAILABLE");
        if (status === 202 && result.data?.verificationRequired === true)
          return response({ verificationRequired: true }, 202);
        if (status === 409) return problem(409, "ACCOUNT_UNAVAILABLE");
      }
      if (action === "email-verification/confirm" && status === 200)
        return sessionReply(request, result.data);
      if ((action === "password-reset/request" || action === "email-verification/resend") && status === 202)
        return response({ accepted: true }, 202);
      if (action === "password-reset/confirm" && status === 204) {
        const reply = new NextResponse(null, { status: 204, headers: { "Cache-Control": "no-store" } });
        const { name, ...options } = cookieOptions(request);
        reply.cookies.set(name, "", { ...options, expires: new Date(0) });
        return reply;
      }
      if (status === 400) {
        if (action === "email-verification/confirm") return problem(400, "EMAIL_VERIFICATION_INVALID");
        if (action === "password-reset/confirm") return problem(400, "RESET_INVALID");
        return invalid();
      }
      return status < 300 ? problem(502, "UPSTREAM_RESPONSE") : upstreamFailure(status);
    } catch {
      return problem(503, "SERVICE_UNAVAILABLE");
    }
  };
}
