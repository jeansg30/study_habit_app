import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/course_evaluation_summary.dart';
import 'package:study_habit_app/providers/course_provider.dart';
import 'package:study_habit_app/providers/habit_provider.dart';
import 'package:study_habit_app/providers/pomodoro_provider.dart';
import 'package:study_habit_app/providers/telegram_provider.dart';
import 'package:study_habit_app/providers/theme_provider.dart';
import 'package:study_habit_app/widgets/course_progress_chart.dart';
import 'package:study_habit_app/widgets/course_syllabus_sheet.dart';
import 'package:study_habit_app/widgets/deliverables_status_chart.dart';
import 'package:study_habit_app/widgets/empty_state.dart';
import 'package:study_habit_app/widgets/habit_trend_chart.dart';
import 'package:study_habit_app/widgets/institution_filter_bar.dart';
import 'package:study_habit_app/widgets/kpi_card.dart';
import 'package:study_habit_app/widgets/pomodoro_distribution_chart.dart';
import 'package:study_habit_app/widgets/pomodoro_trend_chart.dart';
import 'package:study_habit_app/widgets/telegram_reminders_sheet.dart';
import 'package:study_habit_app/widgets/theme_picker_sheet.dart';

/// Módulo 1: Dashboard dinámico con filtro por institución, 4 KPIs y 5 gráficas.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, this.onNavigateToTab});

  final ValueChanged<int>? onNavigateToTab;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buenos días';
    if (hour < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final courseProvider = context.watch<CourseProvider>();
    final habitProvider = context.watch<HabitProvider>();
    final pomodoroProvider = context.watch<PomodoroProvider>();
    final themeLabel = context.select<ThemeProvider, String>(
      (p) => p.selectedThemeLabel,
    );
    final telegramPending = context.select<TelegramProvider, int>(
      (p) => p.pendingRemindersCount,
    );

    final statusCounts = courseProvider.deliverableStatusCounts;
    final pendingWeek = courseProvider.pendingDeliverablesThisWeekCount;
    final academic = courseProvider.overallAcademicSummary;
    final habitsPct = habitProvider.todayCompletionPercentage.round();
    final habitsCompleted = habitProvider.completedHabitsTodayCount;
    final totalHabits = habitProvider.habits.length;
    final maxStreak = habitProvider.habits.fold<int>(
      0,
      (best, h) {
        final s = habitProvider.streakForHabit(h);
        return s > best ? s : best;
      },
    );

    final activeFilter = courseProvider.selectedInstitutionFilter;
    final allowedCourseIds =
        activeFilter == null ? null : courseProvider.filteredCourseIds;

    final visibleSessions = allowedCourseIds == null
        ? pomodoroProvider.sessions
        : pomodoroProvider.sessions
            .where((s) =>
                s.courseId != null && allowedCourseIds.contains(s.courseId))
            .toList();

    final weeklyFocusMin = activeFilter == null
        ? pomodoroProvider.weeklyFocusMinutes
        : pomodoroProvider
            .dailyFocusTrend(days: 7, allowedCourseIds: allowedCourseIds)
            .fold<int>(0, (sum, e) => sum + e.minutes);

    final weeklySessions = pomodoroProvider.weeklySessionsCount;
    final upcoming = courseProvider.upcomingDeliverables.take(6).toList();
    final trendStats = habitProvider.last7DaysCompletionTrend();
    final today = AppDateUtils.dateOnly(DateTime.now());

    final academicValue = academic.averageNormalizedPercent != null
        ? '${academic.averageNormalizedPercent!.round()}%'
        : '${academic.averageCompletionPercent.round()}%';
    final academicSubtitle = academic.averageNormalizedPercent != null
        ? 'Promedio (${academic.gradedCoursesCount} calif.)'
        : 'Avance de cursos';

    final kpiCards = [
      KpiCard(
        title: 'Entregables semana',
        value: '$pendingWeek',
        subtitle: statusCounts.overdue > 0
            ? '${statusCounts.overdue} atrasado(s)'
            : 'Sin atrasos',
        icon: Icons.assignment_outlined,
        accentColor: theme.colorScheme.primary,
      ),
      KpiCard(
        title: 'Rendimiento',
        value: academicValue,
        subtitle: academicSubtitle,
        icon: Icons.school_outlined,
        accentColor: const Color(0xFF0EA5E9),
      ),
      KpiCard(
        title: 'Hábitos hoy',
        value: '$habitsPct%',
        subtitle: totalHabits == 0
            ? 'Sin hábitos aún'
            : '$habitsCompleted/$totalHabits • Racha ${maxStreak}d',
        icon: Icons.check_circle_outline,
        accentColor: const Color(0xFF10B981),
      ),
      KpiCard(
        title: 'Enfoque semanal',
        value: '$weeklyFocusMin min',
        subtitle: activeFilter == null
            ? '$weeklySessions sesión(es)'
            : 'Filtrado por institución',
        icon: Icons.timer_outlined,
        accentColor: const Color(0xFFF59E0B),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isVeryWide = constraints.maxWidth >= 1040;
        final isWide = constraints.maxWidth >= 820;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cabecera dinámica con saludo y acceso rápido a la galería de temas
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
                        _greeting(),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppDateUtils.formatLongDate(DateTime.now()),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: Icon(
                          Icons.send_outlined,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        label: Text(
                          telegramPending > 0
                              ? 'Telegram ($telegramPending)'
                              : 'Telegram',
                        ),
                        onPressed: () => TelegramRemindersSheet.show(context),
                      ),
                      ActionChip(
                        avatar: Icon(
                          Icons.palette_outlined,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                        label: Text(themeLabel),
                        onPressed: () => ThemePickerSheet.show(context),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (courseProvider.needsSchemaUpgrade)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.tertiaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: theme.colorScheme.onTertiaryContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Ejecuta el nuevo supabase_schema.sql en Supabase para activar Instituciones, Malla curricular y Notas.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onTertiaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Filtro por institución educativa
              const InstitutionFilterBar(),
              const SizedBox(height: 16),

              // 1. 4 KPIs (4 columnas en pantallas anchas, 2x2 en iPhone)
              if (isVeryWide)
                Row(
                  children: [
                    for (var i = 0; i < kpiCards.length; i++) ...[
                      Expanded(child: kpiCards[i]),
                      if (i < kpiCards.length - 1) const SizedBox(width: 14),
                    ],
                  ],
                )
              else
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: kpiCards[0]),
                        const SizedBox(width: 12),
                        Expanded(child: kpiCards[1]),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: kpiCards[2]),
                        const SizedBox(width: 12),
                        Expanded(child: kpiCards[3]),
                      ],
                    ),
                  ],
                ),

              const SizedBox(height: 18),

              // 2. Rendimiento por curso + Estado de entregables
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(flex: 6, child: CourseProgressChart()),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 5,
                      child: DeliverablesStatusChart(
                        completed: statusCounts.completed,
                        pendingOnTime: statusCounts.pendingOnTime,
                        overdue: statusCounts.overdue,
                      ),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    const CourseProgressChart(),
                    const SizedBox(height: 16),
                    DeliverablesStatusChart(
                      completed: statusCounts.completed,
                      pendingOnTime: statusCounts.pendingOnTime,
                      overdue: statusCounts.overdue,
                    ),
                  ],
                ),

              const SizedBox(height: 18),

              // 3. Curva de enfoque Pomodoro (7/14d) + Tendencia hábitos (7d)
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: PomodoroTrendChart(
                        dailySeriesBuilder: (days) =>
                            pomodoroProvider.dailyFocusTrend(
                          days: days,
                          allowedCourseIds: allowedCourseIds,
                        ),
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
                    PomodoroTrendChart(
                      dailySeriesBuilder: (days) =>
                          pomodoroProvider.dailyFocusTrend(
                        days: days,
                        allowedCourseIds: allowedCourseIds,
                      ),
                    ),
                    const SizedBox(height: 16),
                    HabitTrendChart(stats: trendStats),
                  ],
                ),

              const SizedBox(height: 18),

              // 4. Distribución Pomodoro + Próximos entregables
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: PomodoroDistributionChart(
                        sessions: visibleSessions,
                        courses: courseProvider.filteredCourses,
                        habits: habitProvider.habits,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _UpcomingDeliverablesCard(
                        upcoming: upcoming,
                        today: today,
                        onNavigateToTab: onNavigateToTab,
                      ),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    PomodoroDistributionChart(
                      sessions: visibleSessions,
                      courses: courseProvider.filteredCourses,
                      habits: habitProvider.habits,
                    ),
                    const SizedBox(height: 16),
                    _UpcomingDeliverablesCard(
                      upcoming: upcoming,
                      today: today,
                      onNavigateToTab: onNavigateToTab,
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _UpcomingDeliverablesCard extends StatelessWidget {
  const _UpcomingDeliverablesCard({
    required this.upcoming,
    required this.today,
    this.onNavigateToTab,
  });

  final List upcoming;
  final DateTime today;
  final ValueChanged<int>? onNavigateToTab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final courseProvider = context.watch<CourseProvider>();

    return Card(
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
                    label: const Text('Calendario'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (upcoming.isEmpty)
              const EmptyState(
                icon: Icons.event_available_outlined,
                title: 'Todo al día',
                subtitle: 'No tienes entregables pendientes por ahora.',
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: upcoming.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = upcoming[index];
                  final course = courseProvider.courseById(item.courseId);
                  final inst = course != null
                      ? courseProvider.institutionById(course.institutionId)
                      : null;
                  final rubric = courseProvider.rubricById(item.rubricId);
                  final isOverdue = item.dueDate.isBefore(today);

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 2,
                    ),
                    leading: Checkbox(
                      value: item.isCompleted,
                      onChanged: (_) =>
                          courseProvider.toggleDeliverableCompleted(item),
                    ),
                    title: Text(
                      item.title,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Wrap(
                      spacing: 5,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (course != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: course.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                inst != null
                                    ? '${course.name} (${inst.displayTag})'
                                    : course.name,
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        if (rubric != null)
                          Text(
                            '• ${rubric.name} ${CourseEvaluationSummary.formatScore(rubric.weightPercent)}%',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        Text(
                          '• ${AppDateUtils.formatShortDate(item.dueDate)}${isOverdue ? ' (Atrasado)' : ''}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isOverdue ? theme.colorScheme.error : null,
                            fontWeight: isOverdue
                                ? FontWeight.w700
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                    trailing: course != null
                        ? IconButton(
                            tooltip: 'Calificar',
                            onPressed: () =>
                                CourseSyllabusSheet.showQuickGradeDialog(
                              context,
                              course: course,
                              deliverable: item,
                            ),
                            icon: Icon(
                              item.grade != null
                                  ? Icons.grade_rounded
                                  : Icons.grade_outlined,
                              size: 20,
                              color: item.grade != null
                                  ? const Color(0xFF10B981)
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        : null,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
