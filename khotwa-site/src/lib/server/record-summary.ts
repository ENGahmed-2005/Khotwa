import "server-only";
const grades = new Set<string>(["التمهيدي", "الأول الأساسي", "الثاني الأساسي", "الثالث الأساسي", "الرابع الأساسي", "الخامس الأساسي", "السادس الأساسي", "السابع الأساسي", "الثامن الأساسي", "التاسع الأساسي", "العاشر الأساسي", "الحادي عشر", "الثاني عشر"]);
const statuses = new Set(["draft", "completed", "approved", "scheduled", "absent", "cancelled", "canceled", "inProgress"]);
const uuid = /^[\da-f]{8}-[\da-f]{4}-[\da-f]{4}-[\da-f]{4}-[\da-f]{12}$/i;
const isoDateTime = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,3})?Z$/;

export function forDashboard(records: unknown[], kind: string) {
  return records.flatMap(row => {
    if (!row || typeof row !== "object" || Array.isArray(row)) return [];
    const item = row as Record<string, unknown>;
    if (item.kind !== kind || item.deletedAt != null || typeof item.id !== "string" || !uuid.test(item.id)
      || typeof item.revision !== "number" || !Number.isSafeInteger(item.revision) || item.revision < 1) return [];
    const raw = item.data && typeof item.data === "object" ? item.data as Record<string, unknown> : {};
    const code = raw.code ?? raw.studentCode;
    const grade = raw.grade ?? raw.gradeAtAssessment;
    const data = {
      ...(kind !== "student" && typeof raw.studentId === "string" && uuid.test(raw.studentId) ? {studentId: raw.studentId} : {}),
      ...(typeof code === "string" && /^ST-[A-F0-9]{8}$/.test(code) ? { studentCode: code } : {}),
      ...(typeof grade === "string" && grades.has(grade) ? { grade } : {}),
      ...(typeof raw.status === "string" && statuses.has(raw.status) ? { status: raw.status } : {}),
    };
    return [{ id: item.id, kind, revision: item.revision,
      ...(typeof item.updatedAt === "string" && isoDateTime.test(item.updatedAt) ? { updatedAt: item.updatedAt } : {}), data }];
  });
}
