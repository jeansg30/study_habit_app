import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:study_habit_app/providers/course_provider.dart';
import 'package:study_habit_app/providers/habit_provider.dart';
import 'package:study_habit_app/providers/pomodoro_provider.dart';

/// Módulo 4: Temporizador Pomodoro configurable y vinculado a un curso o hábito.
class PomodoroScreen extends StatelessWidget {
  const PomodoroScreen({super.key});

  String _formatClock(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _openSettingsDialog(
    BuildContext context,
    PomodoroProvider pomodoro,
  ) async {
    var focus = pomodoro.focusMinutes;
    var rest = pomodoro.breakMinutes;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocalState) {
            return AlertDialog(
              title: const Text('Configurar Pomodoro'),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Minutos de enfoque: $focus min',
                      style: Theme.of(ctx).textTheme.titleSmall,
                    ),
                    Slider(
                      value: focus.toDouble(),
                      min: 5,
                      max: 90,
                      divisions: 17,
                      label: '$focus min',
                      onChanged: (v) => setLocalState(() => focus = v.round()),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [15, 25, 45, 60].map((preset) {
                        return ChoiceChip(
                          label: Text('$preset min'),
                          selected: focus == preset,
                          onSelected: (_) =>
                              setLocalState(() => focus = preset),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Minutos de descanso: $rest min',
                      style: Theme.of(ctx).textTheme.titleSmall,
                    ),
                    Slider(
                      value: rest.toDouble(),
                      min: 1,
                      max: 30,
                      divisions: 29,
                      label: '$rest min',
                      onChanged: (v) => setLocalState(() => rest = v.round()),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    pomodoro.setDurations(
                      focusMinutes: focus,
                      breakMinutes: rest,
                    );
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Aplicar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pomodoro = context.watch<PomodoroProvider>();
    final courses = context.watch<CourseProvider>().courses;
    final habits = context.watch<HabitProvider>().habits;

    final accentColor = pomodoro.isFocusMode
        ? theme.colorScheme.primary
        : const Color(0xFF10B981);

    final timerCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: true, label: Text('Enfoque')),
                    ButtonSegment(value: false, label: Text('Descanso')),
                  ],
                  selected: {pomodoro.isFocusMode},
                  onSelectionChanged: pomodoro.isRunning
                      ? null
                      : (selection) =>
                          pomodoro.setMode(focusMode: selection.first),
                ),
                IconButton(
                  tooltip: 'Configurar tiempos',
                  onPressed: pomodoro.isRunning
                      ? null
                      : () => _openSettingsDialog(context, pomodoro),
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: 230,
              height: 230,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: CircularProgressIndicator(
                      value: pomodoro.progress,
                      strokeWidth: 12,
                      strokeCap: StrokeCap.round,
                      color: accentColor,
                      backgroundColor: accentColor.withValues(alpha: 0.14),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatClock(pomodoro.remainingSeconds),
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        pomodoro.isFocusMode
                            ? '${pomodoro.focusMinutes} min de enfoque'
                            : '${pomodoro.breakMinutes} min de descanso',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                if (!pomodoro.isRunning)
                  FilledButton.icon(
                    onPressed: pomodoro.start,
                    style: FilledButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      pomodoro.isPristine ? 'Iniciar' : 'Reanudar',
                    ),
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: pomodoro.pause,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                    ),
                    icon: const Icon(Icons.pause_rounded),
                    label: const Text('Pausar'),
                  ),
                OutlinedButton.icon(
                  onPressed: pomodoro.isPristine && !pomodoro.isRunning
                      ? null
                      : pomodoro.reset,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                  ),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Reiniciar'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // Selector de vinculación antes de iniciar
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Vincular sesión a:',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<PomodoroLinkType>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: PomodoroLinkType.none,
                    label: Text('Libre'),
                    icon: Icon(Icons.spa_outlined, size: 18),
                  ),
                  ButtonSegment(
                    value: PomodoroLinkType.course,
                    label: Text('Curso'),
                    icon: Icon(Icons.school_outlined, size: 18),
                  ),
                  ButtonSegment(
                    value: PomodoroLinkType.habit,
                    label: Text('Hábito'),
                    icon: Icon(Icons.track_changes_outlined, size: 18),
                  ),
                ],
                selected: {pomodoro.linkType},
                onSelectionChanged: pomodoro.isRunning
                    ? null
                    : (selection) {
                        final type = selection.first;
                        pomodoro.setLink(
                          type: type,
                          courseId: type == PomodoroLinkType.course &&
                                  courses.isNotEmpty
                              ? (pomodoro.selectedCourseId ?? courses.first.id)
                              : null,
                          habitId: type == PomodoroLinkType.habit &&
                                  habits.isNotEmpty
                              ? (pomodoro.selectedHabitId ?? habits.first.id)
                              : null,
                        );
                      },
              ),
            ),
            if (pomodoro.linkType == PomodoroLinkType.course) ...[
              const SizedBox(height: 14),
              if (courses.isEmpty)
                Text(
                  'No tienes cursos creados aún. Ve a "Cursos y Calendario" para agregar uno.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: courses.any(
                    (c) => c.id == pomodoro.selectedCourseId,
                  )
                      ? pomodoro.selectedCourseId
                      : courses.first.id,
                  decoration: const InputDecoration(
                    labelText: 'Selecciona un curso',
                  ),
                  items: courses.map((course) {
                    return DropdownMenuItem(
                      value: course.id,
                      child: Row(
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
                          Text(course.name),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: pomodoro.isRunning
                      ? null
                      : (id) => pomodoro.setLink(
                            type: PomodoroLinkType.course,
                            courseId: id,
                          ),
                ),
            ],
            if (pomodoro.linkType == PomodoroLinkType.habit) ...[
              const SizedBox(height: 14),
              if (habits.isEmpty)
                Text(
                  'No tienes hábitos creados aún. Ve a "Hábitos" para agregar uno.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: habits.any(
                    (h) => h.id == pomodoro.selectedHabitId,
                  )
                      ? pomodoro.selectedHabitId
                      : habits.first.id,
                  decoration: const InputDecoration(
                    labelText: 'Selecciona un hábito',
                  ),
                  items: habits.map((habit) {
                    return DropdownMenuItem(
                      value: habit.id,
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: habit.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(habit.name),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: pomodoro.isRunning
                      ? null
                      : (id) => pomodoro.setLink(
                            type: PomodoroLinkType.habit,
                            habitId: id,
                          ),
                ),
            ],
          ],
        ),
      ),
    );

    final historyCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sesiones recientes',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Total esta semana: ${pomodoro.weeklyFocusMinutes} min',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (pomodoro.sessions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    'Aún no has completado sesiones de enfoque.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: pomodoro.sessions.take(10).length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final session = pomodoro.sessions[index];
                  final course = context
                      .read<CourseProvider>()
                      .courseById(session.courseId);
                  final habit = context
                      .read<HabitProvider>()
                      .habitById(session.habitId);

                  final String label;
                  final Color dotColor;
                  if (course != null) {
                    label = 'Curso: ${course.name}';
                    dotColor = course.color;
                  } else if (habit != null) {
                    label = 'Hábito: ${habit.name}';
                    dotColor = habit.color;
                  } else {
                    label = 'Enfoque libre';
                    dotColor = theme.colorScheme.outline;
                  }

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    title: Text(label),
                    subtitle: Text(
                      DateFormat('d MMM, HH:mm', 'es')
                          .format(session.completedAt),
                    ),
                    trailing: Text(
                      '${session.durationMinutes} min',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 880;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pomodoro',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: timerCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 5, child: historyCard),
                  ],
                )
              else
                Column(
                  children: [
                    timerCard,
                    const SizedBox(height: 16),
                    historyCard,
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}
