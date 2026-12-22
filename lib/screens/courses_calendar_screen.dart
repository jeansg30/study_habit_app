import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/deliverable.dart';
import 'package:study_habit_app/providers/course_provider.dart';
import 'package:study_habit_app/widgets/course_form_dialog.dart';
import 'package:study_habit_app/widgets/deliverable_form_dialog.dart';
import 'package:study_habit_app/widgets/empty_state.dart';

/// Módulo 2: Gestión de cursos (nombre y color) + Calendario de entregables.
class CoursesCalendarScreen extends StatefulWidget {
  const CoursesCalendarScreen({super.key});

  @override
  State<CoursesCalendarScreen> createState() => _CoursesCalendarScreenState();
}

class _CoursesCalendarScreenState extends State<CoursesCalendarScreen> {
  DateTime _focusedDay = AppDateUtils.dateOnly(DateTime.now());
  DateTime _selectedDay = AppDateUtils.dateOnly(DateTime.now());
  CalendarFormat _calendarFormat = CalendarFormat.month;

  Future<void> _createOrEditCourse({Course? existing}) async {
    final result = await CourseFormDialog.show(context, existing: existing);
    if (result == null || !mounted) return;

    final provider = context.read<CourseProvider>();
    if (existing == null) {
      await provider.addCourse(name: result.name, colorHex: result.colorHex);
    } else {
      await provider.updateCourse(
        existing.copyWith(name: result.name, colorHex: result.colorHex),
      );
    }
  }

  Future<void> _confirmDeleteCourse(Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar curso'),
        content: Text(
          '¿Seguro que quieres eliminar "${course.name}"? También se eliminarán sus entregables asociados.',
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
    if (confirmed == true && mounted) {
      await context.read<CourseProvider>().deleteCourse(course.id);
    }
  }

  Future<void> _createOrEditDeliverable({Deliverable? existing}) async {
    final provider = context.read<CourseProvider>();
    if (provider.courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Primero crea al menos un curso para asignar el entregable.'),
        ),
      );
      await _createOrEditCourse();
      if (!mounted || provider.courses.isEmpty) return;
    }

    final result = await DeliverableFormDialog.show(
      context,
      courses: provider.courses,
      initialDate: _selectedDay,
      existing: existing,
    );
    if (result == null || !mounted) return;

    if (existing == null) {
      await provider.addDeliverable(
        courseId: result.courseId,
        title: result.title,
        description: result.description,
        dueDate: result.dueDate,
      );
    } else {
      await provider.updateDeliverable(
        existing.copyWith(
          courseId: result.courseId,
          title: result.title,
          description: result.description,
          dueDate: result.dueDate,
        ),
      );
    }

    setState(() {
      _selectedDay = result.dueDate;
      _focusedDay = result.dueDate;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final courseProvider = context.watch<CourseProvider>();
    final selectedDeliverables =
        courseProvider.deliverablesForDay(_selectedDay);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        final coursesCard = Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Mis cursos',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _createOrEditCourse(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Nuevo curso'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (courseProvider.courses.isEmpty)
                  Text(
                    'Aún no has creado cursos. Agrega uno con nombre y color para organizar tus entregables.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: courseProvider.courses.map((course) {
                      return InputChip(
                        avatar: CircleAvatar(
                          backgroundColor: course.color,
                          radius: 7,
                        ),
                        label: Text(course.name),
                        onPressed: () => _createOrEditCourse(existing: course),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        deleteButtonTooltipMessage: 'Eliminar curso',
                        onDeleted: () => _confirmDeleteCourse(course),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
        );

        final calendarCard = Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: TableCalendar<Deliverable>(
              locale: 'es_ES',
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2035, 12, 31),
              focusedDay: _focusedDay,
              calendarFormat: _calendarFormat,
              availableCalendarFormats: const {
                CalendarFormat.month: 'Mes',
                CalendarFormat.twoWeeks: '2 semanas',
                CalendarFormat.week: 'Semana',
              },
              startingDayOfWeek: StartingDayOfWeek.monday,
              selectedDayPredicate: (day) =>
                  AppDateUtils.isSameDay(_selectedDay, day),
              eventLoader: (day) => courseProvider.deliverablesForDay(day),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = AppDateUtils.dateOnly(selectedDay);
                  _focusedDay = AppDateUtils.dateOnly(focusedDay);
                });
              },
              onFormatChanged: (format) {
                setState(() => _calendarFormat = format);
              },
              onPageChanged: (focusedDay) {
                _focusedDay = focusedDay;
              },
              headerStyle: HeaderStyle(
                titleCentered: true,
                formatButtonShowsNext: false,
                formatButtonDecoration: BoxDecoration(
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                todayTextStyle: TextStyle(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
                selectedDecoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                selectedTextStyle: TextStyle(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              calendarBuilders: CalendarBuilders<Deliverable>(
                markerBuilder: (context, date, events) {
                  if (events.isEmpty) return null;
                  final dots = events.take(4).map((deliverable) {
                    final course =
                        courseProvider.courseById(deliverable.courseId);
                    final color = course?.color ?? theme.colorScheme.primary;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      width: 6.5,
                      height: 6.5,
                      decoration: BoxDecoration(
                        color: deliverable.isCompleted
                            ? color.withValues(alpha: 0.38)
                            : color,
                        shape: BoxShape.circle,
                      ),
                    );
                  }).toList();

                  return Positioned(
                    bottom: 5,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: dots,
                    ),
                  );
                },
              ),
            ),
          ),
        );

        final dayDeliverablesCard = Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppDateUtils.formatLongDate(_selectedDay),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            selectedDeliverables.isEmpty
                                ? 'Sin entregables programados'
                                : '${selectedDeliverables.length} entregable(s)',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => _createOrEditDeliverable(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Agregar'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (selectedDeliverables.isEmpty)
                  EmptyState(
                    icon: Icons.event_note_outlined,
                    title: 'Día libre',
                    subtitle:
                        'Agrega un entregable o examen para esta fecha.',
                    actionLabel: 'Agregar entregable',
                    onAction: () => _createOrEditDeliverable(),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: selectedDeliverables.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final deliverable = selectedDeliverables[index];
                      final course =
                          courseProvider.courseById(deliverable.courseId);

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 4,
                        ),
                        leading: Checkbox(
                          value: deliverable.isCompleted,
                          onChanged: (_) => courseProvider
                              .toggleDeliverableCompleted(deliverable),
                        ),
                        title: Text(
                          deliverable.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            decoration: deliverable.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                            color: deliverable.isCompleted
                                ? theme.colorScheme.onSurfaceVariant
                                : null,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (course != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: course.color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      course.name,
                                      style: theme.textTheme.labelMedium,
                                    ),
                                  ],
                                ),
                              ),
                            if (deliverable.description.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  deliverable.description,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') {
                              _createOrEditDeliverable(existing: deliverable);
                            } else if (action == 'delete') {
                              courseProvider.deleteDeliverable(deliverable.id);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Editar'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Eliminar'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cursos y Calendario',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              coursesCard,
              const SizedBox(height: 16),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: calendarCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 5, child: dayDeliverablesCard),
                  ],
                )
              else
                Column(
                  children: [
                    calendarCard,
                    const SizedBox(height: 16),
                    dayDeliverablesCard,
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}
