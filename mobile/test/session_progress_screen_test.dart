import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khotwa/features/progress_screen.dart';
import 'package:khotwa/models/intervention_session.dart';
import 'package:khotwa/models/session_progress.dart';

InterventionSession _session(
  String id,
  String date, {
  int correct = 4,
  String status = 'completed',
  String support = 'verbal',
}) => InterventionSession(
  id: id,
  studentId: 'synthetic-student',
  planVersionId: 'synthetic-plan',
  goalId: 'synthetic-goal',
  occurredOn: date,
  createdAt: '2026-01-20T12:00:00Z',
  status: status,
  total: status == 'completed' ? 5 : null,
  correct: status == 'completed' ? correct : null,
  support: status == 'completed' ? support : null,
  engagement: status == 'completed' ? 'وصف تفاعل اصطناعي' : null,
  privacyReviewed: true,
);

void main() {
  testWidgets('timeline states each session movement in words', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entries = buildSessionProgress(
      [
        _session('a', '2026-01-03', correct: 3),
        _session('b', '2026-01-10', support: 'partial'),
        _session('c', '2026-01-17', status: 'absent'),
      ],
      const {'type': 'percentage', 'target': 80},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: SessionProgressTimeline(entries: entries),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2026-01-03 · تمت'), findsOneWidget);
    expect(find.text('أول جلسة بنتيجة أداء لهذا الهدف'), findsOneWidget);
    expect(find.text('لم يتحقق معيار الهدف عند هذه الجلسة'), findsOneWidget);
    expect(
      find.text('ارتفعت 20.0 نقطة مئوية عن آخر جلسة سابقة بنتيجة'),
      findsOneWidget,
    );
    expect(find.text('الدعم: من لفظي إلى جزئي (دعم أكبر)'), findsOneWidget);
    expect(find.text('تحقق معيار الهدف عند هذه الجلسة'), findsOneWidget);
    expect(find.text('2026-01-17 · غاب الطالب'), findsOneWidget);
    expect(find.text('لا توجد نتيجة أداء لهذه الجلسة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chart explains the ring only when a session reached the goal', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> pumpChart(List<InterventionSession> sessions) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProgressChart(
                sessions: sessions,
                criterion: const {'type': 'percentage', 'target': 80},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpChart([_session('a', '2026-01-03', correct: 3)]);
    expect(
      find.text('الحلقة حول القيمة: الجلسة بلغت معيار الهدف.'),
      findsNothing,
    );
    await pumpChart([_session('a', '2026-01-03', correct: 4)]);
    expect(
      find.text('الحلقة حول القيمة: الجلسة بلغت معيار الهدف.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
