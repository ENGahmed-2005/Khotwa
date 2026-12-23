import { forDashboard } from "@/lib/server/record-summary";
import { NextRequest } from "next/server";
import { allowedKinds, api, problem, response, sessionOf, upstreamFailure } from "@/lib/server/khotwa";

export async function GET(request: NextRequest) {
  const token = sessionOf(request);
  if (!token) return problem(401, "UNAUTHORIZED");
  const values = [...request.nextUrl.searchParams.entries()];
  const kind = values.length === 1 && values[0]?.[0] === "kind" ? values[0][1] : "";
  if (!allowedKinds.has(kind)) return problem(400, "INVALID_KIND");
  try {
    const result = await api("/v1/records", { token, kind });
    if (result.status !== 200) return upstreamFailure(result.status);
    if (!Array.isArray(result.data?.records)) return problem(502, "UPSTREAM_RESPONSE");
    return response({ records: forDashboard(result.data.records, kind) });
  } catch { return problem(503, "SERVICE_UNAVAILABLE"); }
}
