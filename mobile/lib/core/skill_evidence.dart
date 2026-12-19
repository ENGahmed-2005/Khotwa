import '../data/assessment_templates.dart';
import '../models/assessment.dart';
import '../models/initial_assessment.dart';
import 'plan_api.dart';

// Mirrors backend/src/ai/catalog.ts. Restrict shared IDs to this age card.
const _items = {
  'reading.sound_deletion': ['1a'],
  'reading.sound_substitution': ['1b'],
  'reading.sound_blending': ['1c'],
  'reading.words': ['1d1', '1d2', '1d3', '1d4'],
  'writing.dictation': ['2a', '5a'],
  'writing.handwriting': ['2b'],
  'math.skip_counting': ['3a'],
  'math.addition': ['3b'],
  'math.subtraction': ['3c'],
  'math.word_problems': ['3d', '6d'],
  'reading.fluency': ['4a'],
  'reading.literal_comprehension': ['4b'],
  'reading.inference': ['4c'],
  'language.antonyms': ['4d'],
  'writing.expression': ['5b'],
  'math.multiplication': ['6a'],
  'math.place_value': ['6b'],
  'math.fractions': ['6c'],
};

class SkillEvidence {
  const SkillEvidence(this.summary, [this.level]);
  final String summary;
  final String? level;
}

// Never project free-text observations into the UI summary or AI request.
SkillEvidence explainSkill(
  PlanSkill skill,
  String? student,
  String? source,
  Iterable<AssessmentRecord> cards,
  Iterable<InitialAssessmentRecord> initials,
) {
  const missing = SkillEvidence('بحاجة لمراجعة • لا يوجد دليل مطابق');
  final reviewed = initials.where((a) => a.studentId == student && a.approved);
  final initial = reviewed.where((a) => a.id == source).firstOrNull;
  Iterable<String> levels(InitialAssessmentRecord a) => a.domains
      .expand((d) => d.skills)
      .where(
        (s) =>
            s.id == skill.id &&
            s.evidence.trim().isNotEmpty &&
            performanceLevels.containsKey(s.level),
      )
      .map((s) => s.level);
  if (initial != null) {
    final matches = levels(initial).toList();
    if (matches.length != 1 || matches.single != skill.assessedLevel) {
      return missing;
    }
    return SkillEvidence(
      'تقييم أولي • ${initial.assessedOn} • ${skill.label}',
      matches.single,
    );
  }
  final card = cards
      .where(
        (a) =>
            a.studentId == student &&
            a.id == source &&
            a.status == AssessmentStatus.approved,
      )
      .firstOrNull;
  if (card == null ||
      skill.assessedLevel != null ||
      skill.evidence != 'approvedAcademicAssessment') {
    return missing;
  }
  final tasks = tasksForAge(
    card.ageGroup,
  ).where((t) => _items[skill.id]?.contains(t.id) ?? false);
  if (tasks.isEmpty) return missing;
  final lines = <String>[];
  final outcomes = <ItemJudgment>{};
  bool incomplete = false;
  for (final task in tasks) {
    final r = card.results[task.id];
    if (r == null || !r.isScorable) {
      incomplete = true;
      lines.add(
        '${task.id} • ${r?.execution == ItemExecution.unable
            ? "تعذّر"
            : r?.execution == ItemExecution.performed
            ? "غير قابل للتصحيح"
            : "لم يُجرَ"}',
      );
      continue;
    }
    outcomes.add(r.judgment!);
    final judgment = switch (r.judgment!) {
      ItemJudgment.independentCorrect => 'صحيح باستقلال',
      ItemJudgment.supportedCorrect => 'صحيح بدعم',
      ItemJudgment.incorrect => 'غير صحيح',
      ItemJudgment.notScorable => 'غير قابل للتصحيح',
    };
    final support = switch (r.support) {
      SupportLevel.independent => 'دون دعم',
      SupportLevel.verbal => 'دعم لفظي',
      SupportLevel.partial => 'دعم جزئي',
      SupportLevel.full => 'دعم كامل',
    };
    if ((r.judgment == ItemJudgment.supportedCorrect &&
            r.support == SupportLevel.independent) ||
        (r.judgment == ItemJudgment.independentCorrect &&
            r.support != SupportLevel.independent)) {
      incomplete = true;
    }
    lines.add('${task.id} • $judgment • $support');
  }
  final linked = reviewed
      .where(
        (a) => a.method == 'academicCards' && a.academicAssessmentId == card.id,
      )
      .expand(levels)
      .toSet();
  final conflict =
      outcomes.length > 1 ||
      linked.length > 1 ||
      (linked.contains('mastered') &&
          outcomes.any((v) => v != ItemJudgment.independentCorrect));
  final level = !incomplete && !conflict && linked.length == 1
      ? linked.single
      : null;
  final reason = conflict
      ? 'نتائج متعارضة'
      : incomplete
      ? 'دليل غير مكتمل'
      : 'حددي المستوى من الدليل';
  return SkillEvidence(
    [
      '${card.assessedOn ?? card.createdAt.split("T").first} • نموذج ${card.templateVersion}',
      ...lines,
      if (level == null)
        'بحاجة لمراجعة • $reason'
      else
        'مستوى من تقييم أولي معتمد مرتبط بالبطاقة',
    ].join('\n'),
    level,
  );
}
