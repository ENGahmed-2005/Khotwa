import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/auth_state.dart';
import '../models/assessment.dart';
import '../models/student.dart';
import 'activities_screen.dart';
import 'plans_screen.dart';
import 'reports_screen.dart';
import 'sessions_screen.dart';

class StudentWorkflowPanel extends StatelessWidget {
  const StudentWorkflowPanel({
    super.key,
    required this.state,
    required this.auth,
    required this.student,
    required this.openProfile,
    required this.openAssessment,
  });

  final AppState state;
  final AuthState auth;
  final StudentRecord student;
  final VoidCallback openProfile;
  final Future<void> Function(String? id, bool initial) openAssessment;

  String _status(String value) => switch (value) {
    'pending' => 'محفوظ على هذا الجهاز، بانتظار المزامنة',
    'error' => 'محفوظ محليًا؛ تعذّرت المزامنة',
    'conflict' => 'يحتاج مراجعة تعارض المزامنة',
    _ => 'متزامن مع الخادم',
  };

  @override
  Widget build(BuildContext context) {
    final id = student.id;
    final sync = state.stateFor(id);
    final missingBasics = [
      if (!student.consentConfirmed) 'إقرار الموافقة',
      if (!const {'male', 'female'}.contains(student.gender))
        'صيغة الطالب أو الطالبة',
      if (student.referralReason.trim().isEmpty) 'سبب الإحالة',
    ];
    final assessments = [
      for (final a in state.initialAssessmentsFor(id))
        (
          id: a.id,
          initial: true,
          approved: a.approved,
          date: a.approvedAt ?? a.createdAt,
        ),
      for (final a in state.assessmentsFor(id))
        (
          id: a.id,
          initial: false,
          date: a.approvedAt ?? a.createdAt,
          approved: a.status == AssessmentStatus.approved,
        ),
    ]..sort((a, b) => a.date.compareTo(b.date));
    final approvedAssessments = assessments.where((a) => a.approved).toList();
    final source =
        approvedAssessments
            .where((a) => state.stateFor(a.id) == 'synced')
            .lastOrNull ??
        approvedAssessments.lastOrNull;
    final currentAssessment = source ?? assessments.lastOrNull;
    final plans = state.plans.where((p) => p.studentId == id).toList();
    final approved = plans.where((p) => p.approved).toList()
      ..sort(
        (a, b) => (a.data['version'] as int? ?? 0).compareTo(
          b.data['version'] as int? ?? 0,
        ),
      );
    final plan = approved.lastOrNull;
    final goals = ((plan?.content['goals'] as List?) ?? [])
        .whereType<Map>()
        .map((g) => g['id'])
        .whereType<String>()
        .toList();
    final activities = [
      for (final goal in goals)
        for (final a in state.activitiesForGoal(goal))
          if (a['studentId'] == id && a['planId'] == plan?.id) a,
    ];
    final hasActivity = activities.any((a) => a['status'] == 'approved');
    final sessions = state.sessions
        .where((s) => s.studentId == id && s.planVersionId == plan?.id)
        .toList();
    final hasSyncedSession = sessions.any(
      (s) => state.stateFor(s.id) == 'synced',
    );
    final (String, String, VoidCallback?) next = switch ((
      missingBasics.isNotEmpty,
      sync == 'synced',
      plan != null && state.stateFor(plan.id) != 'synced',
      source != null,
      source != null && state.stateFor(source.id) != 'synced',
      plan != null,
      hasActivity,
      sessions.isNotEmpty,
      hasSyncedSession,
    )) {
      (true, _, _, _, _, _, _, _, _) => (
        'إكمال بيانات الملف',
        'ناقص: ${missingBasics.join('، ')}.',
        openProfile,
      ),
      (_, false, _, _, _, _, _, _, _) => (
        'مراجعة مزامنة الملف',
        'التعديل موجود على الجهاز فقط. زامني الملف قبل طلب المهارات.',
        null,
      ),
      (_, _, true, _, _, _, _, _, _) => (
        'مراجعة مزامنة الخطة',
        'الخطة المعتمدة ليست متزامنة بعد. زامني الخطة للمتابعة.',
        null,
      ),
      (_, _, _, false, _, false, _, _, _) => (
        currentAssessment == null
            ? 'بدء التقييم الأولي'
            : 'مراجعة التقييم واعتماده',
        'يحتاج إعداد الخطة إلى تقييم راجعته المختصة واعتمدته.',
        () => openAssessment(
          currentAssessment?.id,
          currentAssessment?.initial ?? true,
        ),
      ),
      (_, _, _, _, true, false, _, _, _) => (
        'مراجعة مزامنة التقييم',
        'التقييم معتمد على الجهاز فقط. زامنيه أولًا ليتمكن الخادم من قراءة المهارات.',
        null,
      ),
      (_, _, _, _, _, false, _, _, _) => (
        plans.isEmpty ? 'إعداد الخطة' : 'مراجعة مسودة الخطة',
        'ستُفتح الخطة في سياق هذا الطالب. التوليد والاعتماد يتطلبان قرارك.',
        () => _open(
          context,
          PlansScreen(
            auth: auth,
            studentContextId: id,
            assessmentContextId: source?.id,
          ),
        ),
      ),
      (_, _, _, _, _, _, false, false, _) => (
        activities.isEmpty ? 'إعداد نشاط للهدف' : 'مراجعة مسودة النشاط',
        'ستُفتح الخطة المحددة؛ اختاري الهدف عند وجود أكثر من هدف.',
        () => _open(
          context,
          ActivitiesScreen(auth: auth, planContextId: plan!.id),
        ),
      ),
      (_, _, _, _, _, _, _, false, _) => (
        'تسجيل جلسة',
        'تُسجّل الجلسة لهذه الخطة فقط؛ لا تُفترض أي نتيجة.',
        () => _open(
          context,
          SessionsScreen(
            auth: auth,
            studentContextId: id,
            planContextId: plan!.id,
          ),
        ),
      ),
      (_, _, _, _, _, _, _, _, false) => (
        'مراجعة مزامنة الجلسة',
        'الجلسة محفوظة محليًا. زامنيها قبل عرضها في التقرير.',
        null,
      ),
      _ => (
        'إعداد التقرير',
        'اختاري الفترة ونوع التقرير وراجعي الخصوصية قبل التصدير.',
        () =>
            _open(context, ReportsScreen(auth: auth, planContextId: plan!.id)),
      ),
    };
    final theme = Theme.of(context);
    final stages = <(String, String)>[
      (
        'الملف',
        missingBasics.isEmpty
            ? 'البيانات الأساسية مكتملة'
            : 'بيانات تحتاج مراجعة',
      ),
      (
        'التقييم',
        source != null
            ? 'تقييم معتمد • ${_status(state.stateFor(source.id))}'
            : assessments.isEmpty
            ? 'لم يبدأ'
            : 'يحتاج مراجعة واعتمادًا',
      ),
      (
        'الخطة',
        plan != null
            ? 'نسخة معتمدة • ${_status(state.stateFor(plan.id))}'
            : plans.isEmpty
            ? 'لا توجد خطة'
            : 'مسودة غير معتمدة',
      ),
      (
        'النشاط',
        hasActivity
            ? 'نشاط معتمد في النسخة الحالية'
            : activities.isEmpty
            ? 'لا يوجد نشاط في الملف المحلي'
            : 'مسودة تحتاج مراجعة',
      ),
      (
        'الجلسة',
        sessions.isEmpty
            ? 'لا توجد جلسة لهذه الخطة'
            : '${sessions.length} مسجلة • ${sessions.where((s) => state.stateFor(s.id) != 'synced').length} غير متزامنة',
      ),
      (
        'التقرير',
        hasSyncedSession
            ? 'يمكن إعداد التقرير؛ لم يُفترض تصديره'
            : 'لم تُرصد جلسة متزامنة بعد',
      ),
    ];
    return Card(
      key: const ValueKey('student-workflow'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text('مسار الطالب', style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                state.syncing && sync == 'pending'
                    ? 'جارٍ التحقق من المزامنة؛ التعديل محفوظ على الجهاز.'
                    : _status(sync),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'الخطوة التالية: ${next.$1}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(next.$2),
            if (next.$3 != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton(
                  key: const ValueKey('student-next-step'),
                  onPressed: next.$3,
                  child: Text(next.$1),
                ),
              ),
            if (next.$3 == null) ...[
              if (state.syncError != null) Text(state.syncError!),
              FilledButton.icon(
                onPressed: state.syncing ? null : auth.sync,
                icon: const Icon(Icons.sync),
                label: Text(
                  state.syncing ? 'جارٍ المزامنة' : 'مزامنة تغييرات الحساب',
                ),
              ),
            ],
            if (plan != null &&
                state.stateFor(plan.id) == 'synced' &&
                sync == 'synced' &&
                missingBasics.isEmpty &&
                sessions.isNotEmpty)
              OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('تسجيل جلسة أخرى'),
                onPressed: () => _open(
                  context,
                  SessionsScreen(
                    auth: auth,
                    studentContextId: id,
                    planContextId: plan.id,
                  ),
                ),
              ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('حالة المراحل الست'),
              children: [
                for (final stage in stages)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(stage.$1),
                    subtitle: Text(stage.$2),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _open(BuildContext context, Widget screen) =>
      Navigator.push<void>(
        context,
        MaterialPageRoute<void>(builder: (_) => screen),
      );
}
