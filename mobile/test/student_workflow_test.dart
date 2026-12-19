import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:khotwa/core/api_client.dart';
import 'package:khotwa/core/app_state.dart';
import 'package:khotwa/core/auth_state.dart';
import 'package:khotwa/core/workflow_draft_store.dart';
import 'package:khotwa/features/activities_screen.dart';
import 'package:khotwa/features/students_screen.dart';
import 'package:khotwa/models/student.dart';

import 'app_state_test.dart' show FakeStore, SyncServer, stateFor;
import 'encrypted_store_test.dart' show MemorySecrets;
import 'mvp_features_test.dart' show seedPlan;
import 'mvp_screens_test.dart' show largeSurface, launcher;

AuthState authFor(AppState state, http.Client client) =>
    AuthState(
        api: ApiClient(
          baseUrl: 'https://workflow.example.test',
          client: client,
        ),
        secrets: MemorySecrets(),
        storeForOwner: (_) async => FakeStore(),
      )
      ..records = state
      ..ownerId = state.ownerId
      ..token = 'synthetic-session';

Future<StudentRecord> addExample(AppState state) => state.createStudent(
  grade: 'الثاني الأساسي',
  ageYears: 7,
  ageMonths: 0,
  consentConfirmed: true,
  gender: 'male',
  referralReason: 'تدريب افتراضي على دمج الأصوات',
  privacyReviewed: true,
);

http.Response jsonResponse(Object payload, [int status = 200]) => http.Response(
  jsonEncode(payload),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  testWidgets(
    'student hub is RTL and shows local pending without calling the server',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final records = stateFor(FakeStore());
      final student = await addExample(records);
      final mockRequests = <Uri>[];
      final auth = authFor(
        records,
        MockClient((r) async {
          mockRequests.add(r.url);
          return jsonResponse({});
        }),
      );
      await tester.pumpWidget(
        launcher(
          (_) => StudentDetailScreen(
            state: records,
            studentId: student.id,
            auth: auth,
          ),
        ),
      );
      await tester.tap(find.text('افتح الصفحة'));
      await tester.pumpAndSettle();
      final hub = find.byKey(const ValueKey('student-workflow'));
      expect(Directionality.of(tester.element(hub)), TextDirection.rtl);
      expect(find.text('الخطوة التالية: مراجعة مزامنة الملف'), findsOneWidget);
      expect(find.byKey(const ValueKey('student-next-step')), findsNothing);
      expect(mockRequests, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'hub retains plan and single goal; preview feedback does not generate an activity',
    (tester) async {
      await largeSurface(tester);
      final records = stateFor(FakeStore());
      final student = await addExample(records);
      await records.sync(SyncServer().api, 'synthetic-session');
      expect(records.stateFor(student.id), 'synced');
      final plan = await seedPlan(records, student.id);
      final unrelated = {
        ...plan.envelope,
        'id': 'unrelated-plan',
        'data': {...plan.data, 'studentId': 'unrelated-student'},
      };
      final requests = <String>[];
      final pending = Completer<http.Response>();
      final auth = authFor(
        records,
        MockClient((r) async {
          requests.add('${r.method} ${r.url.path}');
          if (r.url.path == '/v1/records') {
            return jsonResponse({
              'records': r.url.queryParameters['kind'] == 'plan'
                  ? [plan.envelope, unrelated]
                  : [],
            });
          }
          if (r.url.path == '/v1/activities/tools') {
            if (r.method == 'PUT') {
              final body = jsonDecode(r.body) as Map;
              expect((body['tools'] as List).single['id'], 'cards');
              expect(body['privacyReviewed'], isTrue);
              return jsonResponse({'revision': 2});
            }
            return jsonResponse({
              'tools': [],
              'configured': false,
              'revision': 1,
            });
          }
          if (r.url.path == '/v1/activities/preview') {
            final body = jsonDecode(r.body) as Map;
            expect(body['studentId'], student.id);
            expect(body['planId'], plan.id);
            expect(
              body['goalId'],
              (plan.content['goals'] as List).single['id'],
            );
            expect(body['privacyReviewed'], isTrue);
            expect(body['syntheticDataConfirmed'], isTrue);
            return pending.future;
          }
          fail('Unexpected request ${r.method} ${r.url.path}');
        }),
      );
      await tester.pumpWidget(
        launcher(
          (_) => StudentDetailScreen(
            state: records,
            studentId: student.id,
            auth: auth,
          ),
        ),
      );
      await tester.tap(find.text('افتح الصفحة'));
      await tester.pumpAndSettle();
      expect(find.text('الخطوة التالية: إعداد نشاط للهدف'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('student-next-step')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ActivitiesScreen>(find.byType(ActivitiesScreen))
            .planContextId,
        plan.id,
      );
      final preview = find.text('معاينة الحقول قبل الإرسال');
      await tester.tap(find.text('البطاقات'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(preview);
      await tester.tap(preview);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'احفظي الأدوات المتاحة أولًا باختيار «تأكيد وحفظ الأدوات المتاحة».',
        ),
        findsOneWidget,
      );
      expect(
        requests.where((r) => r.startsWith('POST') || r.startsWith('PUT')),
        isEmpty,
      );
      await tester.tap(find.text('تأكيد وحفظ الأدوات المتاحة'));
      await tester.pumpAndSettle();
      expect(
        find.text('حُفظ ملف الأدوات. يمكنك الآن مراجعة بقية متطلبات المعاينة.'),
        findsOneWidget,
      );
      await tester.tap(preview);
      await tester.pumpAndSettle();
      expect(
        find.text('أكّدي مراجعة الخصوصية واستخدام البيانات الاصطناعية.'),
        findsOneWidget,
      );
      expect(requests.where((r) => r.startsWith('POST')), isEmpty);
      await tester.tap(
        find.text(
          'راجعت نص الهدف والأدوات وخلوّهما من الأسماء والتشخيص وبيانات التعريف.',
        ),
      );
      await tester.tap(find.text('أستخدم بيانات تجربة اصطناعية فقط.'));
      await tester.tap(preview);
      await tester.pump();
      expect(
        find.text('جارٍ تجهيز المعاينة فقط. لم يُرسل طلب توليد.'),
        findsOneWidget,
      );
      pending.complete(
        jsonResponse({
          'payload': {'domain': 'reading', 'minutes': 20},
          'previewToken': 'synthetic-preview',
          'hash': 'synthetic-hash',
        }),
      );
      await tester.pumpAndSettle();
      expect(find.text('الحمولة التي ستُرسل إلى المولّد'), findsOneWidget);
      final generate = find.widgetWithText(
        FilledButton,
        'توليد المسودة / استعادة نتيجة المحاولة',
      );
      expect(tester.widget<FilledButton>(generate).onPressed, isNull);
      expect(requests.where((r) => r.startsWith('POST')).toList(), [
        'POST /v1/activities/preview',
      ]);
    },
  );

  test(
    'context drafts use encrypted account namespace and reject another owner',
    () async {
      final records = stateFor(FakeStore());
      final auth = authFor(
        records,
        MockClient((_) async => fail('No network')),
      );
      final store = WorkflowDraftStore(auth, records, 'workflow-activity:test');
      await store.write('{"choice":"cards"}');
      expect(jsonDecode((await store.read())!), {'choice': 'cards'});
      expect(records.pendingCount, 0);
      auth.ownerId = 'other-owner';
      await expectLater(store.read(), throwsStateError);
    },
  );
}
