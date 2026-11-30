import 'package:flutter_test/flutter_test.dart';
import 'package:khotwa/models/intervention_session.dart';
import 'package:khotwa/models/session_progress.dart';

InterventionSession _s(
  String id,
  int correct, {
  int total = 5,
  String status = 'completed',
  String support = 'verbal',
  String date = '2026-01-03',
}) => InterventionSession(
  id: id,
  studentId: 'synthetic-student',
  planVersionId: 'synthetic-plan',
  goalId: 'synthetic-goal',
  occurredOn: date,
  createdAt: '2026-01-05T12:00:00Z',
  status: status,
  total: status == 'completed' ? total : null,
  correct: status == 'completed' ? correct : null,
  support: status == 'completed' ? support : null,
  engagement: status == 'completed' ? 'وصف تفاعل اصطناعي' : null,
  privacyReviewed: true,
);

void main() {
  test('each session is compared with the previous scored session', () {
    final entries = buildSessionProgress([
      _s('a', 3), // 60
      _s('b', 4), // 80
      _s('c', 0, status: 'absent'),
      _s('d', 4), // 80, compared with b and not with the absence
      _s('e', 3), // 60
    ], null);
    expect(entries.map((e) => e.number), [1, 2, 3, 4, 5]);
    expect(entries.map((e) => e.trend), [
      SessionTrend.first,
      SessionTrend.up,
      null,
      SessionTrend.same,
      SessionTrend.down,
    ]);
    expect(entries[1].accuracyChange, closeTo(20, 1e-9));
    expect(entries[2].accuracyChange, isNull);
    expect(entries[3].accuracyChange, closeTo(0, 1e-9));
    expect(entries[4].accuracyChange, closeTo(-20, 1e-9));
  });

  test('support change shows more independence or more support', () {
    final entries = buildSessionProgress([
      _s('a', 3, support: 'full'),
      _s('b', 3, support: 'partial'),
      _s('c', 3, support: 'partial'),
      _s('d', 3, support: 'full'),
    ], null);
    expect(entries.map((e) => e.supportChange), [null, 1, 0, -1]);
    expect(entries[1].previousSupport, 'full');
  });

  test('percentage and trials criteria use the plan target', () {
    final percentage = buildSessionProgress(
      [_s('a', 3), _s('b', 4)],
      const {'type': 'percentage', 'target': 80},
    );
    expect(percentage.map((e) => e.criterionMet), [false, true]);
    final trials = buildSessionProgress(
      [_s('a', 3), _s('b', 4)],
      const {'type': 'trials', 'correct': 4, 'total': 5},
    );
    expect(trials.map((e) => e.criterionMet), [false, true]);
  });

  test('floating point noise does not hide a reached target', () {
    final entries = buildSessionProgress(
      [_s('a', 57, total: 100)],
      const {'type': 'percentage', 'target': 57},
    );
    expect(entries.single.criterionMet, isTrue);
  });

  test('consistency needs the last N scored sessions; absence is skipped', () {
    final entries = buildSessionProgress(
      [
        _s('a', 4),
        _s('b', 3),
        _s('c', 4),
        _s('d', 0, status: 'absent'),
        _s('e', 4),
        _s('f', 4),
      ],
      const {'type': 'consistency', 'sessions': 3, 'targetPercent': 80},
    );
    expect(entries.map((e) => e.criterionMet), [
      false,
      false,
      false,
      null,
      false, // c, e and the 60% session are not three in a row yet
      true, // c, e, f are all 80%
    ]);
  });

  test('independence criterion compares support level order', () {
    final entries = buildSessionProgress(
      [
        _s('a', 3, support: 'partial'),
        _s('b', 3, support: 'verbal'),
        _s('c', 3, support: 'independent'),
        _s('d', 3, support: 'full'),
      ],
      const {'type': 'independence', 'support': 'verbal'},
    );
    expect(entries.map((e) => e.criterionMet), [false, true, true, false]);
  });

  test(
    'summary reports first, latest and change without inferring mastery',
    () {
      final entries = buildSessionProgress(
        [_s('a', 2), _s('b', 0, status: 'cancelled'), _s('c', 4)],
        const {'type': 'percentage', 'target': 80},
      );
      final summary = summarizeGoalProgress(entries);
      expect(summary.sessionCount, 3);
      expect(summary.scoredCount, 2);
      expect(summary.firstAccuracy, 40);
      expect(summary.latestAccuracy, 80);
      expect(summary.change, 40);
      expect(summary.criterionMet, isTrue);
      final empty = summarizeGoalProgress(const []);
      expect(empty.scoredCount, 0);
      expect(empty.change, isNull);
      expect(empty.criterionMet, isNull);
    },
  );
}
