import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../models/intervention_session.dart';
import '../models/session_progress.dart';
import '../widgets/common.dart';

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
            const Text(
              'مؤشرات وصفية من الجلسات المسجلة فقط. لا تستنتج هذه الشاشة إتقانًا معياريًا أو تشخيصًا، ولا تخلط نتائج التقييم الأولي بدقة جلسات التدخل.',
            ),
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
            DropdownButtonFormField<String>(
              key: ValueKey('progress-goal-$_planId-$_goalId'),
              initialValue: _goalId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'الهدف العلاجي'),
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
            if (plan != null && goal == null) ...[
              const SectionHeading(
                'مستوى التقدم لكل هدف',
                subtitle: 'اختاري هدفًا لعرض جلساته جلسةً بجلسة.',
              ),
              if (goals.isEmpty) const Text('لا توجد أهداف في هذه الخطة.'),
              for (final g in goals)
                _GoalOverviewCard(
                  behavior: g['behavior'] as String,
                  criterion: Map<String, dynamic>.from(g['criterion'] as Map),
                  summary: summarizeGoalProgress(
                    buildSessionProgress(
                      _sessionsFor(_planId, g['id'] as String),
                      Map<String, dynamic>.from(g['criterion'] as Map),
                    ),
                  ),
                  onOpen: () => setState(() => _goalId = g['id'] as String),
                ),
            ],
            if (goal != null) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => setState(() => _goalId = null),
                  child: const Text('عرض كل أهداف الطالب'),
                ),
              ),
              SectionHeading(
                'معيار الهدف: ${criterionLabelForProgress(criterion!)}',
              ),
              Text(
                'الانتظام: ${attendance.completed} جلسة تمت من ${attendance.scheduled} مجدولة${attendance.percent == null ? '' : ' · ${attendance.percent!.toStringAsFixed(1)}٪'}. تُستبعد الملغاة من المقام، والغياب بلا درجة أداء.',
              ),
              _GoalSummaryCard(summarizeGoalProgress(entries)),
              SwitchListTile(
                title: const Text('عرض خطي بدل الأعمدة'),
                value: _line,
                onChanged: (v) => setState(() => _line = v),
              ),
              if (sessions.isEmpty)
                const Text('لم تُسجل جلسات لهذا الهدف بعد.')
              else
                ProgressChart(
                  sessions: sessions,
                  criterion: criterion,
                  line: _line,
                ),
              const SectionHeading(
                'الجلسات جلسةً بجلسة',
                subtitle: 'أرقام الجلسات هنا هي نفس أرقام محور الرسم.',
              ),
              SessionProgressTimeline(entries: entries),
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
  Widget build(BuildContext context) => Column(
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
                Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ),
      ),
      if (criterionPercent(criterion) != null)
        Text(
          'الخط المتقطع: معيار الهدف ${criterionPercent(criterion)!.toStringAsFixed(1)}٪',
        ),
      const Text('الرمز × يعني غيابًا أو إلغاءً بلا نتيجة، وليس صفرًا.'),
    ],
  );
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter(this.sessions, this.target, this.line, this.color);
  final List<InterventionSession> sessions;
  final double? target;
  final bool line;
  final Color color;
  void _label(
    Canvas canvas,
    String text,
    Offset at, {
    Color color = Colors.black,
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
    const top = 20.0, left = 40.0, bottom = 225.0;
    final width = size.width - left - 12;
    final paint = Paint()
      ..color = Colors.black54
      ..strokeWidth = 1;
    for (var value = 0; value <= 100; value += 25) {
      final y = bottom - (bottom - top) * value / 100;
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - 8, y),
        paint..color = Colors.black12,
      );
      _label(canvas, '$value', Offset(6, y - 7));
    }
    canvas.drawLine(
      const Offset(left, top),
      const Offset(left, bottom),
      paint..color = Colors.black54,
    );
    canvas.drawLine(
      const Offset(left, bottom),
      Offset(size.width - 8, bottom),
      paint,
    );
    if (target != null) {
      final y = bottom - (bottom - top) * target! / 100;
      for (var x = left; x < size.width - 8; x += 10) {
        canvas.drawLine(
          Offset(x, y),
          Offset((x + 6).clamp(0, size.width - 8), y),
          paint
            ..color = Colors.black
            ..strokeWidth = 2,
        );
      }
      _label(
        canvas,
        '${target!.toStringAsFixed(0)}%',
        Offset(left + 3, y - 16),
      );
    }
    Offset? previous;
    for (var i = 0; i < sessions.length; i++) {
      final session = sessions[i],
          x = left + width * (i + .5) / sessions.length;
      _label(canvas, '${i + 1}', Offset(x - 4, bottom + 8));
      final accuracy = session.accuracy;
      if (accuracy == null) {
        _label(canvas, '×', Offset(x - 4, bottom - 22));
        previous = null;
        continue;
      }
      final y = bottom - (bottom - top) * accuracy / 100;
      paint
        ..color = color
        ..strokeWidth = 3;
      if (line) {
        final point = Offset(x, y);
        if (previous != null) canvas.drawLine(previous, point, paint);
        canvas.drawCircle(point, 4, paint);
        previous = point;
      } else {
        canvas.drawRect(Rect.fromLTRB(x - 12, y, x + 12, bottom), paint);
      }
      _label(canvas, accuracy.toStringAsFixed(0), Offset(x - 8, y - 16));
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressPainter old) =>
      old.sessions != sessions ||
      old.target != target ||
      old.line != line ||
      old.color != color;
}

String _pct(double value) => value.toStringAsFixed(1);

String _goalStateText(GoalProgressSummary summary) {
  if (summary.scoredCount == 0) return 'لا توجد نتيجة أداء بعد';
  return switch (summary.criterionMet) {
    true => 'آخر جلسة بنتيجة بلغت معيار الهدف المحدد في الخطة',
    false => 'آخر جلسة بنتيجة دون معيار الهدف المحدد في الخطة',
    null => 'لا يمكن مقارنة هذا المعيار بالأرقام المسجلة',
  };
}

String _changeWords(double change) => change.abs() < 0.05
    ? 'بلا تغيير'
    : change > 0
    ? 'ارتفاع بمقدار ${_pct(change)} نقطة مئوية'
    : 'انخفاض بمقدار ${_pct(change.abs())} نقطة مئوية';

class _GoalSummaryCard extends StatelessWidget {
  const _GoalSummaryCard(this.summary);
  final GoalProgressSummary summary;
  @override
  Widget build(BuildContext context) {
    final change = summary.change;
    return MergeSemantics(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ملخص تقدم الهدف',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                '${summary.scoredCount} جلسة بنتيجة أداء من ${summary.sessionCount} جلسة مسجلة.',
              ),
              if (summary.latestAccuracy != null)
                Text(
                  change == null
                      ? 'آخر دقة: ${_pct(summary.latestAccuracy!)}٪.'
                      : 'الدقة من ${_pct(summary.firstAccuracy!)}٪ في أول جلسة إلى ${_pct(summary.latestAccuracy!)}٪ في آخر جلسة: ${_changeWords(change)}.',
                ),
              Text('${_goalStateText(summary)}.'),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalOverviewCard extends StatelessWidget {
  const _GoalOverviewCard({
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
  Widget build(BuildContext context) => Card(
    child: ListTile(
      isThreeLine: true,
      title: Text(behavior, maxLines: 3, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        summary.sessionCount == 0
            ? 'لم تُسجل جلسات لهذا الهدف بعد · معيار الهدف: ${criterionLabelForProgress(criterion)}'
            : '${summary.scoredCount} جلسة بنتيجة · ${summary.latestAccuracy == null ? '' : 'آخر دقة ${_pct(summary.latestAccuracy!)}٪ · '}${_goalStateText(summary)}',
      ),
      trailing: const Icon(Icons.chevron_left),
      onTap: onOpen,
    ),
  );
}

/// Session-by-session list for one goal. Each card repeats the chart's session
/// number and states the movement in words, so meaning never depends on colour.
class SessionProgressTimeline extends StatelessWidget {
  const SessionProgressTimeline({super.key, required this.entries});
  final List<SessionProgressEntry> entries;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final entry in entries) _SessionProgressCard(entry)],
  );
}

class _SessionProgressCard extends StatelessWidget {
  const _SessionProgressCard(this.entry);
  final SessionProgressEntry entry;
  @override
  Widget build(BuildContext context) {
    final session = entry.session;
    final lines = <String>[];
    if (session.accuracy == null) {
      lines.add('لا توجد نتيجة أداء لهذه الجلسة');
    } else {
      lines.add(
        '${session.correct} صحيحة من ${session.total} · دقة ${_pct(session.accuracy!)}٪ · دعم ${supportLevels[session.support]}',
      );
      lines.add(switch (entry.trend) {
        SessionTrend.first || null => 'أول جلسة بنتيجة أداء لهذا الهدف',
        SessionTrend.up =>
          '▲ ارتفعت ${_pct(entry.accuracyChange!)} نقطة مئوية عن آخر جلسة سابقة بنتيجة',
        SessionTrend.down =>
          '▼ انخفضت ${_pct(entry.accuracyChange!.abs())} نقطة مئوية عن آخر جلسة سابقة بنتيجة',
        SessionTrend.same => '＝ بلا تغيير في الدقة عن آخر جلسة سابقة بنتيجة',
      });
      final support = entry.supportChange;
      if (support != null) {
        lines.add(switch (support) {
          > 0 =>
            'الدعم: من ${supportLevels[entry.previousSupport]} إلى ${supportLevels[session.support]} (استقلالية أكبر)',
          < 0 =>
            'الدعم: من ${supportLevels[entry.previousSupport]} إلى ${supportLevels[session.support]} (دعم أكبر)',
          _ => 'مستوى الدعم بلا تغيير',
        });
      }
      final met = entry.criterionMet;
      if (met != null) {
        lines.add(
          met
              ? 'تحقق معيار الهدف عند هذه الجلسة'
              : 'لم يتحقق معيار الهدف عند هذه الجلسة',
        );
      }
    }
    return MergeSemantics(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                label: 'جلسة رقم ${entry.number}',
                child: ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 16,
                    child: Text('${entry.number}'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${session.occurredOn} · ${sessionStatuses[session.status]}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    for (final line in lines) Text(line),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
