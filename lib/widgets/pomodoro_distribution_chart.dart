import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/habit.dart';
import 'package:study_habit_app/models/pomodoro_session.dart';

enum _DistributionFilter { all, courses, habits }

class _DistributionSlice {
  const _DistributionSlice({
    required this.label,
    required this.category,
    required this.minutes,
    required this.color,
  });

  final String label;
  final String category;
  final int minutes;
  final Color color;
}

/// Gráfica de anillo (fl_chart) que muestra el tiempo de Pomodoro distribuido
/// por curso y por hábito (incluyendo sesiones libres).
class PomodoroDistributionChart extends StatefulWidget {
  const PomodoroDistributionChart({
    super.key,
    required this.sessions,
    required this.courses,
    required this.habits,
  });

  final List<PomodoroSession> sessions;
  final List<Course> courses;
  final List<Habit> habits;

  @override
  State<PomodoroDistributionChart> createState() =>
      _PomodoroDistributionChartState();
}

class _PomodoroDistributionChartState extends State<PomodoroDistributionChart> {
  _DistributionFilter _filter = _DistributionFilter.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slices = _buildSlices(theme);
    final totalMinutes = slices.fold<int>(0, (sum, s) => sum + s.minutes);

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
                      'Tiempo Pomodoro',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Distribución por curso y hábito',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                SegmentedButton<_DistributionFilter>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(
                      value: _DistributionFilter.all,
                      label: Text('Todo'),
                    ),
                    ButtonSegment(
                      value: _DistributionFilter.courses,
                      label: Text('Cursos'),
                    ),
                    ButtonSegment(
                      value: _DistributionFilter.habits,
                      label: Text('Hábitos'),
                    ),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (selection) {
                    setState(() => _filter = selection.first);
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (slices.isEmpty)
              SizedBox(
                height: 190,
                child: Center(
                  child: Text(
                    'Completa una sesión de Pomodoro para ver tu distribución.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 430;
                  final chart = SizedBox(
                    width: 170,
                    height: 170,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            centerSpaceRadius: 48,
                            sectionsSpace: 2.5,
                            sections: slices.map((slice) {
                              return PieChartSectionData(
                                value: slice.minutes.toDouble(),
                                color: slice.color,
                                radius: 26,
                                showTitle: false,
                              );
                            }).toList(),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$totalMinutes',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'min',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );

                  final legend = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: slices.map((slice) {
                      final pct = totalMinutes == 0
                          ? 0
                          : ((slice.minutes / totalMinutes) * 100).round();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: slice.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    slice.label,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    slice.category,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${slice.minutes} min ($pct%)',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );

                  if (compact) {
                    return Column(
                      children: [
                        chart,
                        const SizedBox(height: 16),
                        legend,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      chart,
                      const SizedBox(width: 24),
                      Expanded(child: legend),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  List<_DistributionSlice> _buildSlices(ThemeData theme) {
    final courseMap = {for (final c in widget.courses) c.id: c};
    final habitMap = {for (final h in widget.habits) h.id: h};

    final courseMinutes = <String, int>{};
    final habitMinutes = <String, int>{};
    var freeMinutes = 0;

    for (final s in widget.sessions) {
      if (s.courseId != null) {
        courseMinutes[s.courseId!] =
            (courseMinutes[s.courseId!] ?? 0) + s.durationMinutes;
      } else if (s.habitId != null) {
        habitMinutes[s.habitId!] =
            (habitMinutes[s.habitId!] ?? 0) + s.durationMinutes;
      } else {
        freeMinutes += s.durationMinutes;
      }
    }

    final slices = <_DistributionSlice>[];

    if (_filter == _DistributionFilter.all ||
        _filter == _DistributionFilter.courses) {
      for (final entry in courseMinutes.entries) {
        final course = courseMap[entry.key];
        slices.add(
          _DistributionSlice(
            label: course?.name ?? 'Curso eliminado',
            category: 'Curso',
            minutes: entry.value,
            color: course?.color ?? theme.colorScheme.primary,
          ),
        );
      }
    }

    if (_filter == _DistributionFilter.all ||
        _filter == _DistributionFilter.habits) {
      for (final entry in habitMinutes.entries) {
        final habit = habitMap[entry.key];
        slices.add(
          _DistributionSlice(
            label: habit?.name ?? 'Hábito eliminado',
            category: 'Hábito',
            minutes: entry.value,
            color: habit?.color ?? theme.colorScheme.tertiary,
          ),
        );
      }
    }

    if (_filter == _DistributionFilter.all && freeMinutes > 0) {
      slices.add(
        _DistributionSlice(
          label: 'Enfoque libre',
          category: 'Sin vínculo',
          minutes: freeMinutes,
          color: theme.colorScheme.outline,
        ),
      );
    }

    slices.sort((a, b) => b.minutes.compareTo(a.minutes));
    return slices;
  }
}
