import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/providers/course_provider.dart';
import 'package:study_habit_app/providers/habit_provider.dart';
import 'package:study_habit_app/providers/pomodoro_provider.dart';
import 'package:study_habit_app/widgets/empty_state.dart';
import 'package:study_habit_app/widgets/habit_trend_chart.dart';
import 'package:study_habit_app/widgets/kpi_card.dart';
import 'package:study_habit_app/widgets/pomodoro_distribution_chart.dart';

/// Módulo 1: Dashboard unificado con KPIs, gráficas y próximos entregables.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, this.onNavigateToTab});

  final ValueChanged<int>? onNavigateToTab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final courseProvider = context.watch<CourseProvider>();
    final habitProvider = context.watch<HabitProvider>();
    final pomodoroProvider = context.watch<PomodoroProvider>();

    final pendingWeek = courseProvider.pendingDeliverablesThisWeekCount;
    final habitsPct = habitProvider.todayCompletionPercentage.round();
    final habitsCompleted = habitProvider.completedHabitsTodayCount;
    final totalHabits = habitProvider.habits.length;
    final weeklyFocusMin = pomodoroProvider.weeklyFocusMinutes;
    final upcoming = courseProvider.upcomingDeliverables.take(6).toList();
    final trendStats = habitProvider.last7DaysCompletionTrend();
    final today = AppDateUtils.dateOnly(DateTime.now());

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 820;
        final isMedium = constraints.maxWidth >= 560;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Resumen de hoy',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppDateUtils.formatLongDate(DateTime.now()),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),

              // 1. Tarjetas KPI
              if (isMedium)
                Row(
                  children: [
                    Expanded(
                      child: KpiCard(
                        title: 'Entregables de la semana',
                        value: '$pendingWeek',
                        subtitle: pendingWeek == 1
                            ? 'pendiente esta semana'
                            : 'pendientes esta semana',
                        icon: Icons.assignment_outlined,
                        accentColor: const Color(0xFF4F46E5),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: KpiCard(
                        title: 'Hábitos hoy',
                        value: '$habitsPct%',
                        subtitle: totalHabits == 0
                            ? 'Sin hábitos aún'
                            : '$habitsCompleted de $totalHabits completados',
                        icon: Icons.check_circle_outline,
                        accentColor: const Color(0xFF10B981),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: KpiCard(
                        title: 'Enfoque semanal',
                        value: '$weeklyFocusMin min',
                        subtitle: 'Pomodoro esta semana',
                        icon: Icons.timer_outlined,
                        accentColor: const Color(0xFFF59E0B),
                      ),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    KpiCard(
                      title: 'Entregables de la semana',
                      value: '$pendingWeek',
                      subtitle: pendingWeek == 1
                          ? 'pendiente esta semana'
                          : 'pendientes esta semana',
                      icon: Icons.assignment_outlined,
                      accentColor: const Color(0xFF4F46E5),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: KpiCard(
                            title: 'Hábitos hoy',
                            value: '$habitsPct%',
                            subtitle: totalHabits == 0
                                ? 'Sin hábitos'
                                : '$habitsCompleted/$totalHabits',
                            icon: Icons.check_circle_outline,
                            accentColor: const Color(0xFF10B981),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: KpiCard(
                            title: 'Enfoque semanal',
                            value: '$weeklyFocusMin min',
                            subtitle: 'Pomodoro',
                            icon: Icons.timer_outlined,
                            accentColor: const Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

              const SizedBox(height: 20),

              // 2. Gráficas: Distribución Pomodoro + Tendencia Hábitos
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: PomodoroDistributionChart(
                        sessions: pomodoroProvider.sessions,
                        courses: courseProvider.courses,
                        habits: habitProvider.habits,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: HabitTrendChart(stats: trendStats),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    PomodoroDistributionChart(
                      sessions: pomodoroProvider.sessions,
                      courses: courseProvider.courses,
                      habits: habitProvider.habits,
                    ),
                    const SizedBox(height: 16),
                    HabitTrendChart(stats: trendStats),
                  ],
                ),

              const SizedBox(height: 20),

              // 3. Próximos entregables
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Próximos entregables',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (onNavigateToTab != null)
                            TextButton.icon(
                              onPressed: () => onNavigateToTab!(1),
                              icon: const Icon(Icons.calendar_month, size: 18),
                              label: const Text('Ver calendario'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (upcoming.isEmpty)
                        const EmptyState(
                          icon: Icons.event_available_outlined,
                          title: 'Todo al día',
                          subtitle:
                              'No tienes entregables pendientes por ahora.',
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: upcoming.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = upcoming[index];
                            final course =
                                courseProvider.courseById(item.courseId);
                            final isOverdue = item.dueDate.isBefore(today);

                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              leading: Checkbox(
                                value: item.isCompleted,
                                onChanged: (_) => courseProvider
                                    .toggleDeliverableCompleted(item),
                              ),
                              title: Text(
                                item.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              subtitle: Row(
                                children: [
                                  if (course != null) ...[
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: course.color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        course.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const Text(' • '),
                                  ],
                                  Text(
                                    AppDateUtils.formatShortDate(item.dueDate),
                                    style: TextStyle(
                                      color: isOverdue
                                          ? theme.colorScheme.error
                                          : null,
                                      fontWeight: isOverdue
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                  if (isOverdue)
                                    Text(
                                      ' (Atrasado)',
                                      style: TextStyle(
                                        color: theme.colorScheme.error,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
