import "server-only";
import { NextRequest } from "next/server";
import { problem, validOrigin } from "./khotwa";

export async function authPayload(request: NextRequest) {
  if (!validOrigin(request)) return problem(403, "ORIGIN_NOT_ALLOWED");
  if ((request.headers.get("content-type") ?? "").toLowerCase().split(";")[0].trim() !== "application/json") return problem(415, "INVALID_REQUEST");
  let payload: unknown;
  const reader = request.body?.getReader();
  if (!reader) return problem(400, "INVALID_REQUEST");
  try {
    const decoder = new TextDecoder("utf-8", { fatal: true });
    let bytes = 0, raw = "";
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      bytes += value.byteLength;
      if (bytes > 4096) { await reader.cancel(); return problem(413, "INVALID_REQUEST"); }
      raw += decoder.decode(value, { stream: true });
    }
    payload = JSON.parse(raw + decoder.decode());
  } catch { return problem(400, "INVALID_REQUEST"); }
  if (!payload || typeof payload !== "object" || Array.isArray(payload)) return problem(400, "INVALID_REQUEST");
  return payload as Record<string, unknown>;
}
