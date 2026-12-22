import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/course_evaluation_summary.dart';
import 'package:study_habit_app/models/deliverable.dart';
import 'package:study_habit_app/models/institution.dart';
import 'package:study_habit_app/providers/course_provider.dart';
import 'package:study_habit_app/widgets/course_form_dialog.dart';
import 'package:study_habit_app/widgets/course_syllabus_sheet.dart';
import 'package:study_habit_app/widgets/deliverable_form_dialog.dart';
import 'package:study_habit_app/widgets/empty_state.dart';
import 'package:study_habit_app/widgets/institution_filter_bar.dart';
import 'package:study_habit_app/widgets/institution_form_dialog.dart';

/// Módulo 2: Instituciones educativas, cursos con malla/notas y calendario.
class CoursesCalendarScreen extends StatefulWidget {
  const CoursesCalendarScreen({super.key});

  @override
  State<CoursesCalendarScreen> createState() => _CoursesCalendarScreenState();
}

class _CoursesCalendarScreenState extends State<CoursesCalendarScreen> {
  DateTime _focusedDay = AppDateUtils.dateOnly(DateTime.now());
  DateTime _selectedDay = AppDateUtils.dateOnly(DateTime.now());
  CalendarFormat _calendarFormat = CalendarFormat.month;

  Future<void> _createOrEditInstitution({Institution? existing}) async {
    final result =
        await InstitutionFormDialog.show(context, existing: existing);
    if (result == null || !mounted) return;

    final provider = context.read<CourseProvider>();
    final bool ok;
    if (existing == null) {
      ok = await provider.addInstitution(
        name: result.name,
        shortName: result.shortName,
        termLabel: result.termLabel,
        colorHex: result.colorHex,
        maxGrade: result.maxGrade,
        minPassingGrade: result.minPassingGrade,
      );
    } else {
      ok = await provider.updateInstitution(
        existing.copyWith(
          name: result.name,
          shortName: result.shortName,
          termLabel: result.termLabel,
          colorHex: result.colorHex,
          maxGrade: result.maxGrade,
          minPassingGrade: result.minPassingGrade,
        ),
      );
    }

    if (!ok && mounted && provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }

  Future<void> _confirmDeleteInstitution(Institution institution) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar institución'),
        content: Text(
          '¿Seguro que quieres eliminar "${institution.name}"? Sus cursos no se borrarán y pasarán a "Sin institución".',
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
      await context.read<CourseProvider>().deleteInstitution(institution.id);
    }
  }

  Future<void> _createOrEditCourse({
    Course? existing,
    String? initialInstitutionId,
  }) async {
    final provider = context.read<CourseProvider>();
    final defaultInstId = initialInstitutionId ??
        ((provider.selectedInstitutionFilter != null &&
                provider.selectedInstitutionFilter != kNoInstitutionFilter)
            ? provider.selectedInstitutionFilter
            : null);

    final result = await CourseFormDialog.show(
      context,
      institutions: provider.institutions,
      initialInstitutionId: defaultInstId,
      existing: existing,
    );
    if (result == null || !mounted) return;

    final bool ok;
    if (existing == null) {
      ok = await provider.addCourse(
        name: result.name,
        colorHex: result.colorHex,
        institutionId: result.institutionId,
        maxGrade: result.maxGrade,
        minPassingGrade: result.minPassingGrade,
      );
    } else {
      ok = await provider.updateCourse(
        existing.copyWith(
          name: result.name,
          colorHex: result.colorHex,
          institutionId: result.institutionId,
          clearInstitutionId: result.institutionId == null,
          maxGrade: result.maxGrade,
          minPassingGrade: result.minPassingGrade,
        ),
      );
    }

    if (!ok && mounted && provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }

  Future<void> _confirmDeleteCourse(Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar curso'),
        content: Text(
          '¿Seguro que quieres eliminar "${course.name}"? También se eliminarán su malla y sus entregables asociados.',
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
    final availableCourses = provider.filteredCourses.isNotEmpty
        ? provider.filteredCourses
        : provider.courses;

    if (provider.courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Primero crea al menos un curso para asignar el entregable.',
          ),
        ),
      );
      await _createOrEditCourse();
      if (!mounted || provider.courses.isEmpty) return;
    }

    final result = await DeliverableFormDialog.show(
      context,
      courses: provider.courses,
      rubricsLoader: provider.rubricsForCourse,
      institutionLabelLoader: (c) =>
          provider.institutionById(c.institutionId)?.displayTag,
      initialDate: _selectedDay,
      initialCourseId: existing?.courseId ?? availableCourses.first.id,
      existing: existing,
    );
    if (result == null || !mounted) return;

    if (existing == null) {
      await provider.addDeliverable(
        courseId: result.courseId,
        rubricId: result.rubricId,
        title: result.title,
        description: result.description,
        dueDate: result.dueDate,
        grade: result.grade,
        isCompleted: result.isCompleted,
      );
    } else {
      await provider.updateDeliverable(
        existing.copyWith(
          courseId: result.courseId,
          rubricId: result.rubricId,
          clearRubricId: result.rubricId == null,
          title: result.title,
          description: result.description,
          dueDate: result.dueDate,
          grade: result.grade,
          clearGrade: result.grade == null,
          isCompleted: result.isCompleted,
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
    final activeFilter = courseProvider.selectedInstitutionFilter;

    // Construir grupos visibles de instituciones y cursos
    final visibleInstitutions = activeFilter == null
        ? courseProvider.institutions
        : activeFilter == kNoInstitutionFilter
            ? const <Institution>[]
            : courseProvider.institutions
                .where((i) => i.id == activeFilter)
                .toList();

    final unassignedCourses = (activeFilter == null ||
            activeFilter == kNoInstitutionFilter)
        ? courseProvider.coursesForInstitution(null)
        : const <Course>[];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        final headerCard = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Text(
                  'Cursos y Calendario',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _createOrEditInstitution(),
                      icon: const Icon(Icons.account_balance_outlined, size: 18),
                      label: const Text('Institución'),
                    ),
                    FilledButton.icon(
                      onPressed: () => _createOrEditCourse(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Nuevo curso'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (courseProvider.needsSchemaUpgrade)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SchemaUpgradeBanner(),
              ),
            InstitutionFilterBar(
              onAddInstitution: () => _createOrEditInstitution(),
            ),
          ],
        );

        final coursesSection = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (courseProvider.courses.isEmpty &&
                courseProvider.institutions.isEmpty)
              Card(
                child: EmptyState(
                  icon: Icons.school_outlined,
                  title: 'Organiza tus instituciones y cursos',
                  subtitle:
                      'Crea una institución educativa (ej. UCR, TEC, Idiomas) o agrega directamente tu primer curso con su malla y notas.',
                  actionLabel: 'Crear institución',
                  onAction: () => _createOrEditInstitution(),
                ),
              )
            else ...[
              ...visibleInstitutions.map((inst) {
                final courses = courseProvider.coursesForInstitution(inst.id);
                final scaleLabel =
                    'Escala 0–${CourseEvaluationSummary.formatScore(inst.maxGrade)} (aprueba ${CourseEvaluationSummary.formatScore(inst.minPassingGrade)})';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: inst.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.account_balance_outlined,
                                  size: 20,
                                  color: inst.color,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      inst.name,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      [
                                        if (inst.shortName.trim().isNotEmpty)
                                          inst.shortName.trim(),
                                        if (inst.termLabel.trim().isNotEmpty)
                                          inst.termLabel.trim(),
                                        scaleLabel,
                                      ].join(' • '),
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Agregar curso a ${inst.displayTag}',
                                onPressed: () => _createOrEditCourse(
                                  initialInstitutionId: inst.id,
                                ),
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    _createOrEditInstitution(existing: inst);
                                  } else if (action == 'delete') {
                                    _confirmDeleteInstitution(inst);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Editar institución'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Eliminar institución'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (courses.isEmpty)
                            Text(
                              'Sin cursos aún en esta institución. Pulsa + para agregar uno.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            )
                          else
                            _CourseCardsGrid(
                              courses: courses,
                              onOpenSyllabus: (c) => CourseSyllabusSheet.show(
                                context,
                                courseId: c.id,
                              ),
                              onEdit: (c) => _createOrEditCourse(existing: c),
                              onDelete: _confirmDeleteCourse,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              if (unassignedCourses.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.menu_book_outlined,
                                    size: 20,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    courseProvider.institutions.isEmpty
                                        ? 'Mis cursos'
                                        : 'Cursos sin institución',
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              TextButton.icon(
                                onPressed: () => _createOrEditCourse(),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Curso'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _CourseCardsGrid(
                            courses: unassignedCourses,
                            onOpenSyllabus: (c) => CourseSyllabusSheet.show(
                              context,
                              courseId: c.id,
                            ),
                            onEdit: (c) => _createOrEditCourse(existing: c),
                            onDelete: _confirmDeleteCourse,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ],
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
                    subtitle: 'Agrega un entregable o examen para esta fecha.',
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
                      final inst = course != null
                          ? courseProvider.institutionById(course.institutionId)
                          : null;
                      final rubric =
                          courseProvider.rubricById(deliverable.rubricId);
                      final maxStr = course != null
                          ? CourseEvaluationSummary.formatScore(course.maxGrade)
                          : '100';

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
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 4,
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
                                              ? '${course.name} • ${inst.displayTag}'
                                              : course.name,
                                          style: theme.textTheme.labelMedium,
                                        ),
                                      ],
                                    ),
                                  if (rubric != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme
                                            .colorScheme.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${rubric.name} (${CourseEvaluationSummary.formatScore(rubric.weightPercent)}%)',
                                        style: theme.textTheme.labelSmall,
                                      ),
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
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (course != null)
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () =>
                                    CourseSyllabusSheet.showQuickGradeDialog(
                                  context,
                                  course: course,
                                  deliverable: deliverable,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: deliverable.grade != null
                                        ? const Color(0xFF10B981)
                                            .withValues(alpha: 0.14)
                                        : theme
                                            .colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    deliverable.grade != null
                                        ? '${CourseEvaluationSummary.formatScore(deliverable.grade!)}/$maxStr'
                                        : 'Nota',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: deliverable.grade != null
                                          ? const Color(0xFF10B981)
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            PopupMenuButton<String>(
                              onSelected: (action) {
                                if (action == 'edit') {
                                  _createOrEditDeliverable(
                                    existing: deliverable,
                                  );
                                } else if (action == 'delete') {
                                  courseProvider
                                      .deleteDeliverable(deliverable.id);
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
              headerCard,
              const SizedBox(height: 16),
              coursesSection,
              const SizedBox(height: 6),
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

class _CourseCardsGrid extends StatelessWidget {
  const _CourseCardsGrid({
    required this.courses,
    required this.onOpenSyllabus,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Course> courses;
  final ValueChanged<Course> onOpenSyllabus;
  final ValueChanged<Course> onEdit;
  final ValueChanged<Course> onDelete;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CourseProvider>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 820
            ? 3
            : constraints.maxWidth >= 520
                ? 2
                : 1;
        final spacing = 12.0;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: courses.map((course) {
            final summary = provider.evaluationForCourse(course);
            return SizedBox(
              width: cardWidth,
              child: _CourseCard(
                course: course,
                summary: summary,
                onTap: () => onOpenSyllabus(course),
                onEdit: () => onEdit(course),
                onDelete: () => onDelete(course),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.summary,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Course course;
  final CourseEvaluationSummary summary;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxStr = CourseEvaluationSummary.formatScore(course.maxGrade);
    final accStr =
        CourseEvaluationSummary.formatScore(summary.accumulatedGrade);
    final progress = (summary.completedProgressPercent / 100.0).clamp(0.0, 1.0);

    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: course.color.withValues(alpha: 0.35),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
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
                      course.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    onSelected: (value) {
                      if (value == 'syllabus') onTap();
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'syllabus',
                        child: Text('Malla y notas'),
                      ),
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Editar curso'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Eliminar'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  color: course.color,
                  backgroundColor: course.color.withValues(alpha: 0.14),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      summary.currentAverageOnEvaluated != null
                          ? 'Prom: ${CourseEvaluationSummary.formatScore(summary.currentAverageOnEvaluated!)}/$maxStr'
                          : 'Acum: $accStr/$maxStr',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: course.color,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${summary.rubricDetails.length} rubros • ${summary.completedProgressPercent.round()}%',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Malla y notas',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SchemaUpgradeBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.storage_outlined,
            color: theme.colorScheme.onTertiaryContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Actualiza tu base de datos en Supabase ejecutando el nuevo supabase_schema.sql para habilitar Instituciones, Malla curricular y Notas.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onTertiaryContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
