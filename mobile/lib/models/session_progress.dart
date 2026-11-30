import 'intervention_session.dart';

/// Support levels ordered from most support (0) to most independent (3).
const supportRank = <String, int>{
  'full': 0,
  'partial': 1,
  'verbal': 2,
  'independent': 3,
};

/// Movement of accuracy compared with the previous scored session.
enum SessionTrend { first, up, down, same }

/// Target accuracy (0-100) implied by a goal criterion, or null when the
/// criterion is not accuracy based (for example independence).
double? targetPercentOf(Map<String, dynamic>? criterion) =>
    switch (criterion?['type']) {
      'percentage' => (criterion!['target'] as num).toDouble(),
      'trials' =>
        (criterion!['correct'] as num) / (criterion['total'] as num) * 100,
      'consistency' => (criterion!['targetPercent'] as num).toDouble(),
      _ => null,
    };

/// One session of one goal, with its movement relative to the previous scored
/// session. Sessions without a score (absent/cancelled) carry no comparison and
/// are never treated as zero.
class SessionProgressEntry {
  const SessionProgressEntry({
    required this.number,
    required this.session,
    this.trend,
    this.accuracyChange,
    this.previousSupport,
    this.supportChange,
    this.criterionMet,
  });

  /// 1-based position among all sessions of the goal; matches the chart axis.
  final int number;
  final InterventionSession session;

  /// Null when the session has no performance score.
  final SessionTrend? trend;

  /// Percentage points versus the previous scored session; null for the first.
  final double? accuracyChange;
  final String? previousSupport;

  /// -1 more support, 0 unchanged, 1 more independent; null when not comparable.
  final int? supportChange;

  /// Whether the goal criterion set in the plan was reached as of this session.
  final bool? criterionMet;
}

/// Compact descriptive summary of one goal. It only reports numbers and the
/// plan's own criterion; it does not infer mastery or a diagnosis.
class GoalProgressSummary {
  const GoalProgressSummary({
    required this.sessionCount,
    required this.scoredCount,
    this.firstAccuracy,
    this.latestAccuracy,
    this.latestSupport,
    this.criterionMet,
  });
  final int sessionCount, scoredCount;
  final double? firstAccuracy, latestAccuracy;
  final String? latestSupport;
  final bool? criterionMet;

  /// Percentage points from the first to the latest scored session.
  double? get change =>
      scoredCount < 2 ? null : latestAccuracy! - firstAccuracy!;
}

const _epsilon = 1e-9;

/// Evaluates the criterion at the last element of [scored] (chronological
/// sessions that have a score). For `consistency`, absent/cancelled sessions
/// are skipped: the last N scored sessions must all reach the target.
bool? criterionMetAtLatest(
  Map<String, dynamic>? criterion,
  List<InterventionSession> scored,
) {
  if (criterion == null || scored.isEmpty) return null;
  final latest = scored.last;
  switch (criterion['type']) {
    case 'percentage':
    case 'trials':
      return latest.accuracy! >= targetPercentOf(criterion)! - _epsilon;
    case 'consistency':
      final needed = (criterion['sessions'] as num).toInt();
      if (scored.length < needed) return false;
      final target = targetPercentOf(criterion)!;
      return scored
          .sublist(scored.length - needed)
          .every((s) => s.accuracy! >= target - _epsilon);
    case 'independence':
      final wanted = supportRank[criterion['support']];
      final actual = supportRank[latest.support];
      if (wanted == null || actual == null) return null;
      return actual >= wanted;
    default:
      return null;
  }
}

/// Builds the session-by-session view for one goal. [chronological] must be
/// sorted by date (then id) and contain only that goal's sessions.
List<SessionProgressEntry> buildSessionProgress(
  List<InterventionSession> chronological,
  Map<String, dynamic>? criterion,
) {
  final entries = <SessionProgressEntry>[];
  final scored = <InterventionSession>[];
  for (var i = 0; i < chronological.length; i++) {
    final session = chronological[i];
    final accuracy = session.accuracy;
    if (accuracy == null) {
      entries.add(SessionProgressEntry(number: i + 1, session: session));
      continue;
    }
    final previous = scored.isEmpty ? null : scored.last;
    scored.add(session);
    final change = previous == null ? null : accuracy - previous.accuracy!;
    final trend = change == null
        ? SessionTrend.first
        : change.abs() < 0.05
        ? SessionTrend.same
        : change > 0
        ? SessionTrend.up
        : SessionTrend.down;
    final now = supportRank[session.support];
    final before = previous == null ? null : supportRank[previous.support];
    entries.add(
      SessionProgressEntry(
        number: i + 1,
        session: session,
        trend: trend,
        accuracyChange: change,
        previousSupport: previous?.support,
        supportChange: now == null || before == null
            ? null
            : (now - before).sign,
        criterionMet: criterionMetAtLatest(criterion, scored),
      ),
    );
  }
  return entries;
}

GoalProgressSummary summarizeGoalProgress(List<SessionProgressEntry> entries) {
  final scored = entries.where((e) => e.session.accuracy != null).toList();
  return GoalProgressSummary(
    sessionCount: entries.length,
    scoredCount: scored.length,
    firstAccuracy: scored.isEmpty ? null : scored.first.session.accuracy,
    latestAccuracy: scored.isEmpty ? null : scored.last.session.accuracy,
    latestSupport: scored.isEmpty ? null : scored.last.session.support,
    criterionMet: scored.isEmpty ? null : scored.last.criterionMet,
  );
}
