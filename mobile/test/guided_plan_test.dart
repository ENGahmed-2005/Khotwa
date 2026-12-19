import 'dart:convert';
import 'package:khotwa/data/assessment_templates.dart';
import 'package:khotwa/features/plans_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:khotwa/core/skill_evidence.dart';
import 'package:khotwa/core/plan_api.dart';
import 'package:khotwa/features/students_screen.dart';
import 'package:khotwa/models/assessment.dart';
import 'package:khotwa/models/initial_assessment.dart';
import 'app_state_test.dart' show FakeStore, SyncServer, stateFor;
import 'student_workflow_test.dart' show authFor, addExample, jsonResponse;
import 'mvp_features_test.dart' show syntheticDomain;
import 'mvp_screens_test.dart' show launcher, largeSurface;
import 'plan_api_test.dart' show syntheticPreview, syntheticPlan;

void main() {
  testWidgets(
    'manual correction survives reload and stays scoped to student and assessment',
    (tester) async {
      await largeSurface(tester);
      final state = stateFor(FakeStore());
      final student = await addExample(state);
      final second = await addExample(state);
      Future<String> card(String id) async {
        final a = await state.createAssessment(
          studentId: id,
          privacyReviewed: true,
        );
        for (final task in tasksForAge('6-8')) {
          await state.saveResult(
            assessmentId: a.id,
            itemId: task.id,
            result: task.id == '1a'
                ? const AssessmentItemResult(
                    execution: ItemExecution.performed,
                    judgment: ItemJudgment.independentCorrect,
                  )
                : const AssessmentItemResult(),
          );
        }
        await state.saveSummary(
          assessmentId: a.id,
          strengths: 'أداء تجريبي',
          needs: 'تدريب تجريبي',
          privacyReviewed: true,
        );
        await state.approveAssessment(a.id);
        return a.id;
      }

      final a = await card(student.id),
          b = await card(student.id),
          c = await card(second.id);
      final auth = authFor(
        state,
        MockClient(
          (r) async => jsonResponse(
            r.url.path.endsWith('/skills')
                ? {
                    'skills': [
                      {
                        'skillId': 'reading.sound_deletion',
                        'label': 'حذف الصوت الأول',
                        'evidence': 'approvedAcademicAssessment',
                      },
                    ],
                  }
                : {'records': []},
          ),
        ),
      );
      Future<void> open(String id, String assessment) async {
        await tester.pumpWidget(
          launcher(
            (_) => PlansScreen(
              auth: auth,
              studentContextId: id,
              assessmentContextId: assessment,
            ),
          ),
        );
        await tester.tap(find.text('افتح الصفحة'));
        await tester.pumpAndSettle();
        expect(find.textContaining('صحيح باستقلال'), findsOneWidget);
      }

      Future<void> close() async {
        await tester.tap(find.text('العودة إلى ملف الطالب'));
        await tester.pumpAndSettle();
      }

      final unset = find.byKey(const ValueKey('reading.sound_deletion-null'));
      final manual = find.byKey(
        const ValueKey('reading.sound_deletion-needsSupport'),
      );
      await open(student.id, a);
      await tester.tap(unset);
      await tester.pumpAndSettle();
      await tester.tap(find.text('يحتاج إلى دعم إضافي').last);
      await tester.pumpAndSettle();
      expect(manual, findsOneWidget);
      await close();
      await open(student.id, b);
      expect(unset, findsOneWidget);
      await close();
      await open(second.id, c);
      expect(unset, findsOneWidget);
      await close();
      await open(student.id, a);
      expect(manual, findsOneWidget);
    },
  );

  test(
    'card evidence needs an exact approved level, consistent items and same owner context',
    () {
      const skill = PlanSkill(
        id: 'reading.words',
        label: 'قراءة الكلمات',
        evidence: 'approvedAcademicAssessment',
      );
      const result = AssessmentItemResult(
        execution: ItemExecution.performed,
        judgment: ItemJudgment.supportedCorrect,
        support: SupportLevel.verbal,
        response: 'private',
      );
      final items = {for (int i = 1; i <= 4; i++) '1d$i': result};
      final linked = InitialAssessmentRecord(
        id: 'initial',
        studentId: 'a',
        academicAssessmentId: 'card',
        method: 'academicCards',
        createdAt: '2026-01-01',
        assessedOn: '2026-01-01',
        status: 'approved',
        domains: [
          InitialDomain.fromJson({
            ...syntheticDomain().toJson(),
            'skills': [
              {
                ...syntheticDomain().skills.first.toJson(),
                'id': 'reading.words',
              },
            ],
          }),
        ],
      );
      SkillEvidence read([String student = 'a', String source = 'card']) =>
          explainSkill(
            skill,
            student,
            source,
            [
              AssessmentRecord(
                id: 'card',
                studentId: 'a',
                createdAt: '2026-01-01',
                ageGroup: '6-8',
                templateVersion: '1.1',
                status: AssessmentStatus.approved,
                results: items,
              ),
            ],
            [linked],
          );
      expect(read().level, 'developing');
      expect(read().summary, contains('دعم لفظي'));
      expect(read().summary, isNot(contains('private')));
      expect(read('b').level, isNull);
      expect(read('a', 'other').level, isNull);
      items.remove('1d1');
      expect(read().level, isNull);
      expect(read().summary, contains('بحاجة لمراجعة'));
      items['1d1'] = const AssessmentItemResult(
        execution: ItemExecution.performed,
        judgment: ItemJudgment.incorrect,
      );
      expect(read().level, isNull);
      expect(read().summary, contains('متعارضة'));
    },
  );
  for (final narrow in [false, true]) {
    testWidgets(
      'student detail to reviewed plan, no implicit consent, narrow=$narrow',
      (tester) async {
        if (narrow) {
          await tester.binding.setSurfaceSize(const Size(320, 740));
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          addTearDown(() => tester.binding.setSurfaceSize(null));
        } else {
          await largeSurface(tester);
        }
        final state = stateFor(FakeStore());
        final student = await addExample(state);
        final a = await state.createInitialAssessment(student.id);
        await state.saveInitialAssessment(
          a.copyWith(
            alternativeReason: 'نشاط تعليمي اصطناعي',
            domains: [syntheticDomain()],
            privacyReviewed: true,
          ),
          approve: true,
        );
        await state.sync(SyncServer().api, 'synthetic');
        var sends = 0;
        final auth = authFor(
          state,
          MockClient((r) async {
            if (r.url.path.endsWith('/skills')) {
              return jsonResponse({
                'skills': [
                  {
                    'skillId': 'reading.letters',
                    'label': 'الحروف',
                    'level': 'developing',
                    'evidence': 'approvedAlternativeAssessment',
                  },
                ],
              });
            }
            if (r.url.path.endsWith('/records')) {
              return jsonResponse({'records': []});
            }
            final body = jsonDecode(r.body) as Map;
            if (r.url.path.endsWith('/preview')) {
              expect(body['assessmentId'], a.id);
              expect(body['studentId'], student.id);
              expect(body['skills'], [
                {
                  'skillId': 'reading.letters',
                  'level': 'developing',
                  'evidence': 'approvedAlternativeAssessment',
                },
              ]);
              return jsonResponse(syntheticPreview().toJson());
            }
            expect(r.url.path, '/v1/ai/generate');
            expect(body['confirmedHash'], syntheticPreview().hash);
            expect(body['confirmed'], true);
            sends++;
            final plan = syntheticPlan();
            plan['data']['studentId'] = student.id;
            plan['parentId'] = student.id;
            return jsonResponse({'record': plan});
          }),
        );
        await tester.pumpWidget(
          launcher(
            (_) => StudentDetailScreen(
              state: state,
              studentId: student.id,
              auth: auth,
            ),
          ),
        );
        Future<void> press(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await press(find.text('افتح الصفحة'));
        await press(find.byKey(const ValueKey('student-next-step')));
        final choice = find.byKey(
          const ValueKey('include-skill-reading.letters'),
        );
        if (narrow) {
          await tester.scrollUntilVisible(
            choice,
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          return;
        }
        expect(tester.widget<CheckboxListTile>(choice).value, isTrue);
        await press(choice);
        await press(find.byTooltip('تحديث الخطط'));
        expect(tester.widget<CheckboxListTile>(choice).value, isFalse);
        await press(choice);
        await press(find.textContaining('أؤكد أن ملف التجربة'));
        await press(find.text('معاينة الحقول قبل الإرسال'));
        final generate = find.byKey(const Key('generate-plan'));
        expect(tester.widget<FilledButton>(generate).onPressed, isNull);
        expect(sends, 0);
        await press(find.byKey(const Key('confirm-ai-send')));
        await press(generate);
        expect(sends, 1);
        expect(
          find.textContaining('مسودة مقترحة — غير معتمدة'),
          findsOneWidget,
        );
      },
    );
  }
}
