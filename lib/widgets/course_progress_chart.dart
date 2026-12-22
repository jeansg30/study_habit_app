import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:study_habit_app/models/course_evaluation_summary.dart';
import 'package:study_habit_app/providers/course_provider.dart';
import 'package:study_habit_app/widgets/course_syllabus_sheet.dart';

enum _CourseChartMode { grade, completion }

/// Gráfica de barras horizontales comparando rendimiento y avance por curso.
class CourseProgressChart extends StatefulWidget {
  const CourseProgressChart({super.key});

  @override
  State<CourseProgressChart> createState() => _CourseProgressChartState();
}

class _CourseProgressChartState extends State<CourseProgressChart> {
  _CourseChartMode _mode = _CourseChartMode.grade;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<CourseProvider>();
    final courses = provider.filteredCourses;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rendimiento por curso',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Toca un curso para abrir su malla y notas',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                SegmentedButton<_CourseChartMode>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(
                      value: _CourseChartMode.grade,
                      label: Text('Nota'),
                    ),
                    ButtonSegment(
                      value: _CourseChartMode.completion,
                      label: Text('Avance'),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (sel) {
                    setState(() => _mode = sel.first);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (courses.isEmpty)
              SizedBox(
                height: 150,
                child: Center(
                  child: Text(
                    'Agrega cursos en "Cursos" para comparar tu progreso.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              Column(
                children: courses.map((course) {
                  final summary = provider.evaluationForCourse(course);
                  final inst = provider.institutionById(course.institutionId);
                  final maxStr =
                      CourseEvaluationSummary.formatScore(course.maxGrade);
                  final accStr = CourseEvaluationSummary.formatScore(
                    summary.accumulatedGrade,
                  );

                  final double barValue;
                  final String trailingLabel;
                  final String subLabel;

                  if (_mode == _CourseChartMode.grade) {
                    final avgPct = summary.normalizedAveragePercent;
                    barValue = ((avgPct ?? summary.completedProgressPercent) /
                            100.0)
                        .clamp(0.0, 1.0);
                    trailingLabel = summary.currentAverageOnEvaluated != null
                        ? '${CourseEvaluationSummary.formatScore(summary.currentAverageOnEvaluated!)} / $maxStr'
                        : 'Sin notas';
                    subLabel =
                        'Acum: $accStr/$maxStr • ${CourseEvaluationSummary.formatScore(summary.evaluatedWeightPercent)}% eval.';
                  } else {
                    barValue =
                        (summary.completedProgressPercent / 100.0).clamp(0.0, 1.0);
                    trailingLabel =
                        '${summary.completedProgressPercent.round()}%';
                    subLabel =
                        '${summary.completedDeliverables}/${summary.totalDeliverables} entregables';
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => CourseSyllabusSheet.show(
                        context,
                        courseId: course.id,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: course.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    inst != null
                                        ? '${course.name} (${inst.displayTag})'
                                        : course.name,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  trailingLabel,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: course.color,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: barValue,
                                minHeight: 10,
                                color: course.color,
                                backgroundColor:
                                    course.color.withValues(alpha: 0.14),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  subLabel,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (summary.alreadyPassed)
                                  Text(
                                    'Aprobando ✓',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: const Color(0xFF10B981),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  )
                                else if (summary.isAtRisk)
                                  Text(
                                    'En riesgo',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}
