import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/khotwa_theme.dart';
import '../models/intervention_session.dart';
import '../models/session_progress.dart';
import '../widgets/common.dart';
import '../widgets/khotwa_ui.dart';

// Status colours that are not in the shared palette. Meaning is always carried
// by an icon and text as well, never by colour alone.
const _metBackground = Color(0xFFE2F1EE);
const _belowAccent = Color(0xFF9A6410);

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, required this.state});
  final AppState state;
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  String? _planId, _goalId;
  bool _line = false;

  List<InterventionSession> _sessionsFor(String? planId, String? goalId) =>
      widget.state.sessions
          .where((s) => s.planVersionId == planId && s.goalId == goalId)
          .toList()
        ..sort(
          (a, b) => a.occurredOn.compareTo(b.occurredOn) == 0
              ? a.id.compareTo(b.id)
              : a.occurredOn.compareTo(b.occurredOn),
        );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.state,
    builder: (context, _) {
      final plans = widget.state.plans.where((p) => p.approved).toList();
      final plan = plans.where((p) => p.id == _planId).firstOrNull;
      final goals = ((plan?.content['goals'] as List?) ?? [])
          .map((g) => Map<String, dynamic>.from(g as Map))
          .toList();
      final goal = goals.where((g) => g['id'] == _goalId).firstOrNull;
      final sessions = _sessionsFor(_planId, _goalId);
      final attendance = AttendanceSummary.fromSessions(sessions);
      final criterion = goal == null
          ? null
          : Map<String, dynamic>.from(goal['criterion'] as Map);
      final entries = buildSessionProgress(sessions, criterion);
      return Scaffold(
        appBar: AppBar(title: const Text('رحلة التقدم')),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const PrototypeNote(),
            const KhotwaPageIntro(
              title: 'رحلة التقدم، جلسة بجلسة',
              description:
                  'تابعي أداء الطالب على كل هدف من جلسة إلى أخرى، مقارنةً بمعيار الهدف في خطته.',
              icon: Icons.insights_rounded,
            ),
            Text(
              'مؤشرات وصفية من الجلسات المسجلة فقط. لا تستنتج هذه الشاشة إتقانًا معياريًا أو تشخيصًا، ولا تخلط نتائج التقييم الأولي بدقة جلسات التدخل.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: KhotwaPalette.muted),
            ),
            const SizedBox(height: 12),
            KhotwaSectionCard(
              title: 'اختيار الطالب والهدف',
              icon: Icons.tune_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _planId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'خطة الطالب المعتمدة',
                    ),
                    items: plans
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              '${widget.state.studentById(p.studentId).code} · نسخة ${p.data['version']}',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() {
                      _planId = v;
                      _goalId = null;
                    }),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    key: ValueKey('progress-goal-$_planId-$_goalId'),
                    initialValue: _goalId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'الهدف العلاجي',
                    ),
                    items: goals
                        .map(
                          (g) => DropdownMenuItem(
                            value: g['id'] as String,
                            child: Text(
                              g['behavior'] as String,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 3,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _goalId = v),
                  ),
                ],
              ),
            ),
            if (plans.isEmpty)
              const KhotwaEmptyState(
                title: 'لا توجد خطة معتمدة بعد',
                message:
                    'اعتمدي خطة لطالب وسجلي جلساته، وستظهر رحلة تقدمه هنا.',
                icon: Icons.assignment_ind_outlined,
              )
            else if (plan == null)
              const KhotwaEmptyState(
                title: 'اختاري خطة الطالب',
                message:
                    'بعد اختيار الخطة يظهر مستوى التقدم لكل هدف من أهدافها.',
                icon: Icons.checklist_rounded,
              )
            else if (goal == null) ...[
              if (goals.isEmpty)
                const KhotwaEmptyState(
                  title: 'لا توجد أهداف في هذه الخطة',
                  message: 'أضيفي أهدافًا إلى الخطة لتتبع تقدمها هنا.',
                  icon: Icons.flag_outlined,
                )
              else
                KhotwaSectionCard(
                  title: 'مستوى التقدم لكل هدف',
                  subtitle: 'اختاري هدفًا لعرض جلساته جلسةً بجلسة.',
                  icon: Icons.insights_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final g in goals)
                        _GoalOverviewTile(
                          behavior: g['behavior'] as String,
                          criterion: Map<String, dynamic>.from(
                            g['criterion'] as Map,
                          ),
                          summary: summarizeGoalProgress(
                            buildSessionProgress(
                              _sessionsFor(_planId, g['id'] as String),
                              Map<String, dynamic>.from(g['criterion'] as Map),
                            ),
                          ),
                          onOpen: () =>
                              setState(() => _goalId = g['id'] as String),
                        ),
                    ],
                  ),
                ),
            ] else ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => setState(() => _goalId = null),
                  icon: const Icon(Icons.checklist_rounded),
                  label: const Text('عرض كل أهداف الطالب'),
                ),
              ),
              if (sessions.isEmpty)
                const KhotwaEmptyState(
                  title: 'لا جلسات لهذا الهدف بعد',
                  message:
                      'بعد تسجيل أول جلسة على هذا الهدف يظهر الرسم وتفاصيل كل جلسة هنا.',
                  icon: Icons.show_chart_rounded,
                )
              else ...[
                _GoalSummaryCard(
                  summary: summarizeGoalProgress(entries),
                  criterionLabel: criterionLabelForProgress(criterion!),
                  attendanceNote:
                      'الانتظام: ${attendance.completed} جلسة تمت من ${attendance.scheduled} مجدولة${attendance.percent == null ? '' : ' · ${attendance.percent!.toStringAsFixed(1)}٪'}. تُستبعد الملغاة من المقام، والغياب بلا درجة أداء.',
                ),
                KhotwaSectionCard(
                  title: 'الأداء عبر الجلسات',
                  icon: Icons.show_chart_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('عرض خطي بدل الأعمدة'),
                        value: _line,
                        onChanged: (v) => setState(() => _line = v),
                      ),
                      ProgressChart(
                        sessions: sessions,
                        criterion: criterion,
                        line: _line,
                      ),
                    ],
                  ),
                ),
                KhotwaSectionCard(
                  title: 'الجلسات جلسةً بجلسة',
                  subtitle: 'أرقام الجلسات هنا هي نفس أرقام محور الرسم.',
                  icon: Icons.checklist_rounded,
                  child: SessionProgressTimeline(entries: entries),
                ),
              ],
            ],
          ],
        ),
      );
    },
  );
}

String criterionLabelForProgress(Map<String, dynamic> criterion) =>
    switch (criterion['type']) {
      'percentage' => 'دقة ${criterion['target']}٪',
      'trials' => '${criterion['correct']} من ${criterion['total']} محاولة',
      'consistency' =>
        'دقة ${criterion['targetPercent']}٪ عبر ${criterion['sessions']} جلسات',
      'independence' => 'دعم ${supportLevels[criterion['support']]}',
      _ => 'راجعي معيار الهدف',
    };
double? criterionPercent(Map<String, dynamic>? criterion) =>
    targetPercentOf(criterion);

String _pct(double value) => value.toStringAsFixed(1);

String _goalStateText(GoalProgressSummary summary) {
  if (summary.scoredCount == 0) return 'لا توجد نتيجة أداء بعد';
  return switch (summary.criterionMet) {
    true => 'آخر جلسة بنتيجة بلغت معيار الهدف المحدد في الخطة',
    false => 'آخر جلسة بنتيجة دون معيار الهدف المحدد في الخطة',
    null => 'لا يمكن مقارنة هذا المعيار بالأرقام المسجلة',
  };
}

String _shortState(GoalProgressSummary summary) {
  if (summary.scoredCount == 0) return 'لا نتيجة أداء بعد';
  return switch (summary.criterionMet) {
    true => 'آخر جلسة بلغت المعيار',
    false => 'آخر جلسة دون المعيار',
    null => 'تعذرت المقارنة بالمعيار',
  };
}

String _changeShort(double change) => change.abs() < 0.05
    ? 'بلا تغيير'
    : change > 0
    ? 'ارتفاع ${_pct(change)}'
    : 'انخفاض ${_pct(change.abs())}';

/// Pill that states whether the goal criterion was reached. Icon and text carry
/// the meaning; the colour only reinforces it.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.met, required this.label});
  final bool? met;
  final String label;
  @override
  Widget build(BuildContext context) {
    final (background, accent, icon) = switch (met) {
      true => (_metBackground, KhotwaPalette.teal, Icons.check_circle_outline),
      false => (KhotwaPalette.paleAmber, _belowAccent, Icons.flag_outlined),
      null => (
        KhotwaPalette.paleBlue,
        KhotwaPalette.muted,
        Icons.remove_circle_outline,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: KhotwaPalette.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      constraints: const BoxConstraints(minWidth: 132),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: KhotwaPalette.paleBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    ),
  );
}

class _GoalSummaryCard extends StatelessWidget {
  const _GoalSummaryCard({
    required this.summary,
    required this.criterionLabel,
    required this.attendanceNote,
  });
  final GoalProgressSummary summary;
  final String criterionLabel, attendanceNote;
  @override
  Widget build(BuildContext context) {
    final change = summary.change;
    return KhotwaSectionCard(
      title: 'ملخص تقدم الهدف',
      subtitle: 'معيار الهدف: $criterionLabel',
      icon: Icons.insights_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _StatTile(
                'جلسات بنتيجة',
                '${summary.scoredCount} من ${summary.sessionCount}',
              ),
              if (summary.firstAccuracy != null)
                _StatTile('أول دقة', '${_pct(summary.firstAccuracy!)}٪'),
              if (summary.latestAccuracy != null)
                _StatTile('آخر دقة', '${_pct(summary.latestAccuracy!)}٪'),
              if (change != null)
                _StatTile('التغير (نقطة مئوية)', _changeShort(change)),
            ],
          ),
          const SizedBox(height: 14),
          _StatusChip(
            met: summary.criterionMet,
            label: _goalStateText(summary),
          ),
          const SizedBox(height: 12),
          Text(attendanceNote, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _GoalOverviewTile extends StatelessWidget {
  const _GoalOverviewTile({
    required this.behavior,
    required this.criterion,
    required this.summary,
    required this.onOpen,
  });
  final String behavior;
  final Map<String, dynamic> criterion;
  final GoalProgressSummary summary;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      button: true,
      child: Material(
        color: KhotwaPalette.cream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: KhotwaPalette.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        behavior,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'معيار الهدف: ${criterionLabelForProgress(criterion)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _StatusChip(
                            met: summary.criterionMet,
                            label: _shortState(summary),
                          ),
                          if (summary.latestAccuracy != null)
                            _StatusChip(
                              met: null,
                              label:
                                  'آخر دقة ${_pct(summary.latestAccuracy!)}٪ · ${summary.scoredCount} جلسة',
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(Icons.chevron_left, color: KhotwaPalette.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Session-by-session list for one goal. Each tile repeats the chart's session
/// number and states the movement in words, so meaning never depends on colour.
class SessionProgressTimeline extends StatelessWidget {
  const SessionProgressTimeline({super.key, required this.entries});
  final List<SessionProgressEntry> entries;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final entry in entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _SessionProgressTile(entry),
        ),
    ],
  );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.icon, this.text, {this.color = KhotwaPalette.muted});
  final IconData icon;
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _SessionProgressTile extends StatelessWidget {
  const _SessionProgressTile(this.entry);
  final SessionProgressEntry entry;

  @override
  Widget build(BuildContext context) {
    final session = entry.session;
    final children = <Widget>[
      Text(
        '${session.occurredOn} · ${sessionStatuses[session.status]}',
        style: Theme.of(context).textTheme.titleSmall,
      ),
    ];
    if (session.accuracy == null) {
      children.add(
        const _InfoLine(
          Icons.event_busy_outlined,
          'لا توجد نتيجة أداء لهذه الجلسة',
        ),
      );
    } else {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${session.correct} صحيحة من ${session.total} · دقة ${_pct(session.accuracy!)}٪ · دعم ${supportLevels[session.support]}',
          ),
        ),
      );
      children.add(switch (entry.trend) {
        SessionTrend.first || null => const _InfoLine(
          Icons.flag_outlined,
          'أول جلسة بنتيجة أداء لهذا الهدف',
        ),
        SessionTrend.up => _InfoLine(
          Icons.arrow_upward_rounded,
          'ارتفعت ${_pct(entry.accuracyChange!)} نقطة مئوية عن آخر جلسة سابقة بنتيجة',
          color: KhotwaPalette.teal,
        ),
        SessionTrend.down => _InfoLine(
          Icons.arrow_downward_rounded,
          'انخفضت ${_pct(entry.accuracyChange!.abs())} نقطة مئوية عن آخر جلسة سابقة بنتيجة',
          color: _belowAccent,
        ),
        SessionTrend.same => const _InfoLine(
          Icons.drag_handle_rounded,
          'بلا تغيير في الدقة عن آخر جلسة سابقة بنتيجة',
        ),
      });
      final support = entry.supportChange;
      if (support != null) {
        final from = supportLevels[entry.previousSupport];
        final to = supportLevels[session.support];
        children.add(
          _InfoLine(Icons.accessibility_new, switch (support) {
            > 0 => 'الدعم: من $from إلى $to (استقلالية أكبر)',
            < 0 => 'الدعم: من $from إلى $to (دعم أكبر)',
            _ => 'مستوى الدعم بلا تغيير',
          }),
        );
      }
      final met = entry.criterionMet;
      if (met != null) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _StatusChip(
                met: met,
                label: met
                    ? 'تحقق معيار الهدف عند هذه الجلسة'
                    : 'لم يتحقق معيار الهدف عند هذه الجلسة',
              ),
            ),
          ),
        );
      }
    }
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: KhotwaPalette.cream,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: KhotwaPalette.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: 'جلسة رقم ${entry.number}',
              child: ExcludeSemantics(
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: KhotwaPalette.navy,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${entry.number}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProgressChart extends StatelessWidget {
  const ProgressChart({
    super.key,
    required this.sessions,
    this.criterion,
    this.line = false,
  });
  final List<InterventionSession> sessions;
  final Map<String, dynamic>? criterion;
  final bool line;
  @override
  Widget build(BuildContext context) {
    final met = buildSessionProgress(
      sessions,
      criterion,
    ).map((e) => e.criterionMet).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('دقة الأداء (%) عبر الجلسات بالتسلسل الزمني'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: (sessions.length * 64.0 + 60).clamp(300, 100000),
            height: 270,
            child: Semantics(
              label:
                  'رسم ${line ? 'خطي' : 'أعمدة'} لدقة الأداء؛ القيم والتواريخ مكتوبة أسفله',
              child: CustomPaint(
                painter: _ProgressPainter(
                  sessions,
                  criterionPercent(criterion),
                  line,
                  met,
                ),
              ),
            ),
          ),
        ),
        if (criterionPercent(criterion) != null)
          Text(
            'الخط المتقطع: معيار الهدف ${criterionPercent(criterion)!.toStringAsFixed(1)}٪',
          ),
        if (met.contains(true))
          const Text('الحلقة حول القيمة: الجلسة بلغت معيار الهدف.'),
        const Text('الرمز × يعني غيابًا أو إلغاءً بلا نتيجة، وليس صفرًا.'),
      ],
    );
  }
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter(this.sessions, this.target, this.line, this.met);
  final List<InterventionSession> sessions;
  final double? target;
  final bool line;
  final List<bool?> met;

  void _label(
    Canvas canvas,
    String text,
    Offset at, {
    Color color = KhotwaPalette.ink,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: 11, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at);
  }

  @override
  void paint(Canvas canvas, Size size) {
    const top = 32.0, left = 40.0, bottom = 225.0;
    final right = size.width - 8;
    final width = size.width - left - 12;
    double yOf(double value) => bottom - (bottom - top) * value / 100;

    if (target != null) {
      canvas.drawRect(
        Rect.fromLTRB(left, top, right, yOf(target!)),
        Paint()..color = KhotwaPalette.teal.withValues(alpha: .08),
      );
    }
    final grid = Paint()
      ..color = KhotwaPalette.line
      ..strokeWidth = 1;
    for (var value = 0; value <= 100; value += 25) {
      final y = yOf(value.toDouble());
      canvas.drawLine(Offset(left, y), Offset(right, y), grid);
      _label(canvas, '$value', Offset(6, y - 7), color: KhotwaPalette.muted);
    }
    final axis = Paint()
      ..color = KhotwaPalette.muted
      ..strokeWidth = 1;
    canvas.drawLine(const Offset(left, top), const Offset(left, bottom), axis);
    canvas.drawLine(const Offset(left, bottom), Offset(right, bottom), axis);
    if (target != null) {
      final y = yOf(target!);
      final dash = Paint()
        ..color = KhotwaPalette.amber
        ..strokeWidth = 2.5;
      for (var x = left; x < right; x += 10) {
        canvas.drawLine(Offset(x, y), Offset((x + 6).clamp(0, right), y), dash);
      }
      _label(
        canvas,
        '${target!.toStringAsFixed(0)}%',
        Offset(left + 3, y - 16),
        color: _belowAccent,
      );
    }
    final ink = Paint()..color = KhotwaPalette.navy;
    final stroke = Paint()
      ..color = KhotwaPalette.navy
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final ring = Paint()
      ..color = KhotwaPalette.teal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    Offset? previous;
    for (var i = 0; i < sessions.length; i++) {
      final x = left + width * (i + .5) / sessions.length;
      _label(canvas, '${i + 1}', Offset(x - 4, bottom + 8));
      final accuracy = sessions[i].accuracy;
      if (accuracy == null) {
        _label(
          canvas,
          '×',
          Offset(x - 4, bottom - 22),
          color: KhotwaPalette.muted,
        );
        previous = null;
        continue;
      }
      final y = yOf(accuracy);
      final reached = i < met.length && met[i] == true;
      if (line) {
        final point = Offset(x, y);
        if (previous != null) canvas.drawLine(previous, point, stroke);
        canvas.drawCircle(point, 4.5, ink);
        previous = point;
      } else {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTRB(x - 12, y, x + 12, bottom),
            topLeft: const Radius.circular(6),
            topRight: const Radius.circular(6),
          ),
          ink,
        );
      }
      if (reached) canvas.drawCircle(Offset(x, y), line ? 9 : 7, ring);
      _label(
        canvas,
        accuracy.toStringAsFixed(0),
        Offset(x - 8, y - (reached ? 27 : 16)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressPainter old) =>
      old.sessions != sessions ||
      old.target != target ||
      old.line != line ||
      old.met != met;
}
