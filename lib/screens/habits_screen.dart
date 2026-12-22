import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:study_habit_app/models/habit.dart';
import 'package:study_habit_app/providers/habit_provider.dart';
import 'package:study_habit_app/widgets/empty_state.dart';
import 'package:study_habit_app/widgets/habit_form_dialog.dart';

/// Módulo 3: Hábitos diarios con contador (- / +), barra de progreso y racha.
class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  Future<void> _createOrEditHabit(
    BuildContext context, {
    Habit? existing,
  }) async {
    final result = await HabitFormDialog.show(context, existing: existing);
    if (result == null || !context.mounted) return;

    final provider = context.read<HabitProvider>();
    if (existing == null) {
      await provider.addHabit(
        name: result.name,
        colorHex: result.colorHex,
        targetCount: result.targetCount,
        unit: result.unit,
      );
    } else {
      await provider.updateHabit(
        existing.copyWith(
          name: result.name,
          colorHex: result.colorHex,
          targetCount: result.targetCount,
          unit: result.unit,
        ),
      );
    }
  }

  Future<void> _confirmDeleteHabit(BuildContext context, Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar hábito'),
        content: Text(
          '¿Seguro que quieres eliminar "${habit.name}" y su historial?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<HabitProvider>().deleteHabit(habit.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final habitProvider = context.watch<HabitProvider>();
    final habits = habitProvider.habits;
    final completedToday = habitProvider.completedHabitsTodayCount;
    final pct = habitProvider.todayCompletionPercentage.round();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hábitos de hoy',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    habits.isEmpty
                        ? 'Define tus metas diarias contables'
                        : '$completedToday de ${habits.length} completados ($pct%)',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: () => _createOrEditHabit(context),
                icon: const Icon(Icons.add),
                label: const Text('Nuevo hábito'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (habits.isEmpty)
            Card(
              child: EmptyState(
                icon: Icons.track_changes_outlined,
                title: 'Sin hábitos registrados',
                subtitle:
                    'Crea hábitos con metas como "8 vasos de agua", "20 páginas" o "1 vez".',
                actionLabel: 'Crear primer hábito',
                onAction: () => _createOrEditHabit(context),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 780;
                if (!isWide) {
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: habits.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _HabitCard(
                      habit: habits[index],
                      onEdit: () => _createOrEditHabit(
                        context,
                        existing: habits[index],
                      ),
                      onDelete: () =>
                          _confirmDeleteHabit(context, habits[index]),
                    ),
                  );
                }

                // Cuadrícula de 2 columnas en macOS / pantallas anchas.
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: habits.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    mainAxisExtent: 176,
                  ),
                  itemBuilder: (context, index) => _HabitCard(
                    habit: habits[index],
                    onEdit: () => _createOrEditHabit(
                      context,
                      existing: habits[index],
                    ),
                    onDelete: () =>
                        _confirmDeleteHabit(context, habits[index]),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.onEdit,
    required this.onDelete,
  });

  final Habit habit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<HabitProvider>();
    final todayCount = provider.todayCount(habit.id);
    final streak = provider.streakForHabit(habit);
    final isDone = todayCount >= habit.targetCount;
    final progress = (todayCount / habit.targetCount).clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: habit.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    habit.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: streak > 0
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.16)
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 16,
                        color: streak > 0
                            ? const Color(0xFFF59E0B)
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$streak d',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'delete') onDelete();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Editar')),
                    PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: habit.color,
                backgroundColor: habit.color.withValues(alpha: 0.15),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        '$todayCount / ${habit.targetCount}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isDone ? habit.color : null,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          habit.unit,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isDone) ...[
                        const SizedBox(width: 8),
                        Icon(
                          Icons.verified_rounded,
                          size: 18,
                          color: habit.color,
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Restar 1',
                  onPressed: todayCount > 0
                      ? () => provider.decrementToday(habit)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Sumar 1',
                  style: IconButton.styleFrom(
                    backgroundColor: habit.color,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => provider.incrementToday(habit),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
