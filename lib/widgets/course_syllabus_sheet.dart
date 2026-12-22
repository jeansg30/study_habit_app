import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:study_habit_app/config/app_theme.dart';
import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/course_evaluation_summary.dart';
import 'package:study_habit_app/models/course_rubric.dart';
import 'package:study_habit_app/models/deliverable.dart';
import 'package:study_habit_app/providers/course_provider.dart';
import 'package:study_habit_app/widgets/course_form_dialog.dart';
import 'package:study_habit_app/widgets/deliverable_form_dialog.dart';

/// Hoja modal interactiva con la malla curricular, porcentajes, entregables
/// y calculadora de notas del curso.
class CourseSyllabusSheet extends StatelessWidget {
  const CourseSyllabusSheet({
    super.key,
    required this.courseId,
  });

  final String courseId;

  static Future<void> show(
    BuildContext context, {
    required String courseId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 720),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.92,
        child: CourseSyllabusSheet(courseId: courseId),
      ),
    );
  }

  /// Diálogo rápido para registrar o actualizar la calificación de un entregable.
  static Future<void> showQuickGradeDialog(
    BuildContext context, {
    required Course course,
    required Deliverable deliverable,
  }) async {
    final controller = TextEditingController(
      text: deliverable.grade != null
          ? CourseEvaluationSummary.formatScore(deliverable.grade!)
          : '',
    );
    final formKey = GlobalKey<FormState>();
    final maxLabel = CourseEvaluationSummary.formatScore(course.maxGrade);

    final action = await showDialog<({bool save, double? grade})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Calificar entregable'),
        content: SizedBox(
          width: 340,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deliverable.title,
                  style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: controller,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Nota obtenida (0–$maxLabel)',
                    hintText: 'Ej. ${CourseEvaluationSummary.formatScore(course.minPassingGrade)}',
                  ),
                  validator: (value) {
                    final raw = value?.trim().replaceAll(',', '.') ?? '';
                    if (raw.isEmpty) return 'Ingresa una nota o pulsa "Quitar".';
                    final parsed = double.tryParse(raw);
                    if (parsed == null || parsed < 0 || parsed > course.maxGrade) {
                      return 'Debe estar entre 0 y $maxLabel.';
                    }
                    return null;
                  },
                  onFieldSubmitted: (_) {
                    if (formKey.currentState?.validate() ?? false) {
                      final parsed = double.tryParse(
                        controller.text.trim().replaceAll(',', '.'),
                      );
                      Navigator.of(ctx).pop((save: true, grade: parsed));
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          if (deliverable.grade != null)
            TextButton(
              onPressed: () =>
                  Navigator.of(ctx).pop((save: true, grade: null)),
              child: const Text('Quitar nota'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final parsed = double.tryParse(
                controller.text.trim().replaceAll(',', '.'),
              );
              Navigator.of(ctx).pop((save: true, grade: parsed));
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (action == null || !action.save || !context.mounted) return;
    await context.read<CourseProvider>().updateDeliverableGrade(
          deliverable,
          action.grade,
        );
  }

  Future<void> _editCourse(BuildContext context, Course course) async {
    final provider = context.read<CourseProvider>();
    final result = await CourseFormDialog.show(
      context,
      institutions: provider.institutions,
      existing: course,
    );
    if (result == null || !context.mounted) return;

    await provider.updateCourse(
      course.copyWith(
        name: result.name,
        colorHex: result.colorHex,
        institutionId: result.institutionId,
        clearInstitutionId: result.institutionId == null,
        maxGrade: result.maxGrade,
        minPassingGrade: result.minPassingGrade,
      ),
    );
  }

  Future<void> _addOrEditRubric(
    BuildContext context, {
    required Course course,
    required double configuredWeight,
    CourseRubric? existing,
  }) async {
    const suggestions = [
      'Parciales',
      'Quices',
      'Tareas',
      'Laboratorios',
      'Proyecto Final',
      'Participación',
    ];
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final remaining = math.max(
      0.0,
      100.0 - configuredWeight + (existing?.weightPercent ?? 0.0),
    );
    final weightCtrl = TextEditingController(
      text: existing != null
          ? CourseEvaluationSummary.formatScore(existing.weightPercent)
          : (remaining > 0 ? CourseEvaluationSummary.formatScore(remaining) : ''),
    );
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<({String name, double weight})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Agregar rubro' : 'Editar rubro'),
        content: SizedBox(
          width: 390,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del rubro',
                      hintText: 'Ej. Parciales, Tareas, Proyecto',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Ingresa un nombre para el rubro.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: suggestions.map((label) {
                      return ActionChip(
                        label: Text(label),
                        onPressed: () {
                          nameCtrl.text = label;
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Porcentaje del curso (%)',
                      hintText: 'Ej. 30',
                      helperText:
                          'Disponible para llegar a 100%: ${CourseEvaluationSummary.formatScore(remaining)}%',
                    ),
                    validator: (v) {
                      final parsed = double.tryParse(
                        (v ?? '').trim().replaceAll(',', '.'),
                      );
                      if (parsed == null || parsed <= 0 || parsed > 100) {
                        return 'Ingresa un valor entre 1 y 100.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final parsed = double.tryParse(
                    weightCtrl.text.trim().replaceAll(',', '.'),
                  ) ??
                  0;
              Navigator.of(ctx).pop(
                (name: nameCtrl.text.trim(), weight: parsed),
              );
            },
            child: Text(existing == null ? 'Agregar' : 'Guardar'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    weightCtrl.dispose();

    if (saved == null || !context.mounted) return;
    final provider = context.read<CourseProvider>();
    if (existing == null) {
      await provider.addRubric(
        courseId: course.id,
        name: saved.name,
        weightPercent: saved.weight,
      );
    } else {
      await provider.updateRubric(
        existing.copyWith(name: saved.name, weightPercent: saved.weight),
      );
    }
  }

  Future<void> _addOrEditDeliverable(
    BuildContext context, {
    required Course course,
    String? initialRubricId,
    Deliverable? existing,
  }) async {
    final provider = context.read<CourseProvider>();
    final result = await DeliverableFormDialog.show(
      context,
      courses: provider.courses,
      rubricsLoader: provider.rubricsForCourse,
      institutionLabelLoader: (c) =>
          provider.institutionById(c.institutionId)?.displayTag,
      initialDate: existing?.dueDate ?? DateTime.now(),
      initialCourseId: course.id,
      initialRubricId: initialRubricId,
      existing: existing,
    );
    if (result == null || !context.mounted) return;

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
  }

  Future<void> _confirmDeleteRubric(
    BuildContext context,
    CourseRubric rubric,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar rubro'),
        content: Text(
          '¿Eliminar "${rubric.name}"? Los entregables vinculados quedarán en "Sin rubro" y no se borrarán.',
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
      await context.read<CourseProvider>().deleteRubric(rubric.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<CourseProvider>();
    final course = provider.courseById(courseId);

    if (course == null) {
      return const Center(child: Text('Curso no encontrado.'));
    }

    final institution = provider.institutionById(course.institutionId);
    final summary = provider.evaluationForCourse(course);
    final maxStr = CourseEvaluationSummary.formatScore(course.maxGrade);
    final minPassStr =
        CourseEvaluationSummary.formatScore(course.minPassingGrade);
    final configuredStr =
        CourseEvaluationSummary.formatScore(summary.configuredWeightPercent);
    final isExact100 = (summary.configuredWeightPercent - 100.0).abs() < 0.01;

    return Column(
      children: [
        // Handle y cabecera
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 36,
                    decoration: BoxDecoration(
                      color: course.color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          course.name,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          [
                            if (institution != null) institution.displayTag,
                            'Escala 0–$maxStr (aprueba $minPassStr)',
                          ].join(' • '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Editar curso',
                    onPressed: () => _editCourse(context, course),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Contenido desplazable
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Tarjeta de Nota Acumulada y Calculadora de Aprobación
              _SummaryCard(
                course: course,
                summary: summary,
                isExact100: isExact100,
                configuredStr: configuredStr,
                maxStr: maxStr,
                minPassStr: minPassStr,
              ),
              const SizedBox(height: 20),

              // Encabezado de Rubros
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Malla curricular (${summary.rubricDetails.length} rubros)',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _addOrEditRubric(
                      context,
                      course: course,
                      configuredWeight: summary.configuredWeightPercent,
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Agregar rubro'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (summary.rubricDetails.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          Icons.pie_chart_outline_rounded,
                          size: 36,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Define cómo se evalúa este curso',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ejemplo: Parciales 40%, Tareas 30%, Proyecto 30%. Luego vincula tus entregables y notas.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...summary.rubricDetails.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final detail = entry.value;
                  final accent = AppTheme
                      .presetColors[idx % AppTheme.presetColors.length];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RubricCard(
                      course: course,
                      detail: detail,
                      accentColor: accent,
                      onEditRubric: () => _addOrEditRubric(
                        context,
                        course: course,
                        configuredWeight: summary.configuredWeightPercent,
                        existing: detail.rubric,
                      ),
                      onDeleteRubric: () =>
                          _confirmDeleteRubric(context, detail.rubric),
                      onAddDeliverable: () => _addOrEditDeliverable(
                        context,
                        course: course,
                        initialRubricId: detail.rubric.id,
                      ),
                      onEditDeliverable: (d) => _addOrEditDeliverable(
                        context,
                        course: course,
                        existing: d,
                      ),
                      onQuickGrade: (d) => showQuickGradeDialog(
                        context,
                        course: course,
                        deliverable: d,
                      ),
                      onToggleDone: (d) =>
                          provider.toggleDeliverableCompleted(d),
                      onDeleteDeliverable: (d) =>
                          provider.deleteDeliverable(d.id),
                    ),
                  );
                }),

              // Entregables sin rubro asignado
              if (summary.unassignedDeliverables.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Entregables sin rubro (${summary.unassignedDeliverables.length})',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => _addOrEditDeliverable(
                                context,
                                course: course,
                              ),
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Agregar'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ...summary.unassignedDeliverables.map((d) {
                          return _DeliverableSyllabusRow(
                            course: course,
                            deliverable: d,
                            sharePercent:
                                summary.sharePercentForDeliverable(d),
                            onToggleDone: () =>
                                provider.toggleDeliverableCompleted(d),
                            onQuickGrade: () => showQuickGradeDialog(
                              context,
                              course: course,
                              deliverable: d,
                            ),
                            onEdit: () => _addOrEditDeliverable(
                              context,
                              course: course,
                              existing: d,
                            ),
                            onDelete: () => provider.deleteDeliverable(d.id),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.course,
    required this.summary,
    required this.isExact100,
    required this.configuredStr,
    required this.maxStr,
    required this.minPassStr,
  });

  final Course course;
  final CourseEvaluationSummary summary;
  final bool isExact100;
  final String configuredStr;
  final String maxStr;
  final String minPassStr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accStr =
        CourseEvaluationSummary.formatScore(summary.accumulatedGrade);
    final avgStr = summary.currentAverageOnEvaluated != null
        ? CourseEvaluationSummary.formatScore(summary.currentAverageOnEvaluated!)
        : '—';

    final Color bannerBg;
    final Color bannerFg;
    final IconData bannerIcon;
    final String bannerText;

    if (summary.alreadyPassed) {
      bannerBg = const Color(0xFF10B981).withValues(alpha: 0.16);
      bannerFg = const Color(0xFF10B981);
      bannerIcon = Icons.verified_rounded;
      bannerText =
          '¡Ya aseguraste la nota mínima para aprobar ($minPassStr / $maxStr)!';
    } else if (summary.isAtRisk) {
      bannerBg = theme.colorScheme.errorContainer;
      bannerFg = theme.colorScheme.onErrorContainer;
      bannerIcon = Icons.warning_amber_rounded;
      bannerText = summary.neededAverageToPass == null
          ? 'Ya se evaluó el 100% y faltó para llegar a $minPassStr / $maxStr.'
          : 'En riesgo: necesitarías ${CourseEvaluationSummary.formatScore(summary.neededAverageToPass!)} / $maxStr en el ${CourseEvaluationSummary.formatScore(summary.remainingWeightPercent)}% restante.';
    } else if (summary.neededAverageToPass != null) {
      bannerBg = theme.colorScheme.primaryContainer.withValues(alpha: 0.55);
      bannerFg = theme.colorScheme.onPrimaryContainer;
      bannerIcon = Icons.calculate_outlined;
      bannerText =
          'Necesitas promediar ${CourseEvaluationSummary.formatScore(summary.neededAverageToPass!)} / $maxStr en el ${CourseEvaluationSummary.formatScore(summary.remainingWeightPercent)}% restante para aprobar.';
    } else {
      bannerBg = theme.colorScheme.surfaceContainerHighest;
      bannerFg = theme.colorScheme.onSurfaceVariant;
      bannerIcon = Icons.info_outline;
      bannerText = 'Registra calificaciones para calcular lo que necesitas.';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Nota acumulada',
                    value: '$accStr / $maxStr',
                    sub:
                        '${CourseEvaluationSummary.formatScore(summary.evaluatedWeightPercent)}% evaluado',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricTile(
                    label: 'Promedio actual',
                    value: avgStr,
                    sub: summary.gradedDeliverables == 0
                        ? 'Sin notas aún'
                        : '${summary.gradedDeliverables} calificado(s)',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricTile(
                    label: 'Malla',
                    value: '$configuredStr%',
                    sub: isExact100 ? 'Completa ✓' : 'Meta: 100%',
                    valueColor: isExact100
                        ? const Color(0xFF10B981)
                        : const Color(0xFFF59E0B),
                  ),
                ),
              ],
            ),
            if (summary.rubricDetails.isNotEmpty) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 10,
                  child: Row(
                    children: [
                      ...summary.rubricDetails.asMap().entries.map((entry) {
                        final flex = math.max(
                          1,
                          (entry.value.rubric.weightPercent * 10).round(),
                        );
                        return Expanded(
                          flex: flex,
                          child: Container(
                            margin: const EdgeInsets.only(right: 1.5),
                            color: AppTheme.presetColors[
                                entry.key % AppTheme.presetColors.length],
                          ),
                        );
                      }),
                      if (summary.configuredWeightPercent < 100)
                        Expanded(
                          flex: math.max(
                            1,
                            ((100 - summary.configuredWeightPercent) * 10)
                                .round(),
                          ),
                          child: Container(
                            color: theme.colorScheme.surfaceContainerHighest,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: bannerBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(bannerIcon, size: 18, color: bannerFg),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      bannerText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: bannerFg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.sub,
    this.valueColor,
  });

  final String label;
  final String value;
  final String sub;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          sub,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _RubricCard extends StatelessWidget {
  const _RubricCard({
    required this.course,
    required this.detail,
    required this.accentColor,
    required this.onEditRubric,
    required this.onDeleteRubric,
    required this.onAddDeliverable,
    required this.onEditDeliverable,
    required this.onQuickGrade,
    required this.onToggleDone,
    required this.onDeleteDeliverable,
  });

  final Course course;
  final RubricEvaluationDetail detail;
  final Color accentColor;
  final VoidCallback onEditRubric;
  final VoidCallback onDeleteRubric;
  final VoidCallback onAddDeliverable;
  final ValueChanged<Deliverable> onEditDeliverable;
  final ValueChanged<Deliverable> onQuickGrade;
  final ValueChanged<Deliverable> onToggleDone;
  final ValueChanged<Deliverable> onDeleteDeliverable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final weightStr =
        CourseEvaluationSummary.formatScore(detail.rubric.weightPercent);
    final earnedStr =
        CourseEvaluationSummary.formatScore(detail.earnedGradePoints);
    final maxPtsStr =
        CourseEvaluationSummary.formatScore(detail.maxGradePoints);

    return Card(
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
                    color: accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    detail.rubric.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$weightStr%',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  onSelected: (value) {
                    if (value == 'edit') onEditRubric();
                    if (value == 'delete') onDeleteRubric();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Editar rubro')),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Eliminar rubro'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Aporte: $earnedStr / $maxPtsStr pts • ${detail.completedCount}/${detail.deliverables.length} completados',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                TextButton.icon(
                  onPressed: onAddDeliverable,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Entregable'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            if (detail.deliverables.isNotEmpty) ...[
              const Divider(height: 12),
              ...detail.deliverables.map((d) {
                return _DeliverableSyllabusRow(
                  course: course,
                  deliverable: d,
                  sharePercent: detail.itemSharePercent,
                  onToggleDone: () => onToggleDone(d),
                  onQuickGrade: () => onQuickGrade(d),
                  onEdit: () => onEditDeliverable(d),
                  onDelete: () => onDeleteDeliverable(d),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

class _DeliverableSyllabusRow extends StatelessWidget {
  const _DeliverableSyllabusRow({
    required this.course,
    required this.deliverable,
    required this.sharePercent,
    required this.onToggleDone,
    required this.onQuickGrade,
    required this.onEdit,
    required this.onDelete,
  });

  final Course course;
  final Deliverable deliverable;
  final double? sharePercent;
  final VoidCallback onToggleDone;
  final VoidCallback onQuickGrade;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxStr = CourseEvaluationSummary.formatScore(course.maxGrade);
    final hasGrade = deliverable.grade != null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Checkbox(
            value: deliverable.isCompleted,
            onChanged: (_) => onToggleDone(),
            visualDensity: VisualDensity.compact,
          ),
          Expanded(
            child: InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deliverable.title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        decoration: deliverable.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      [
                        AppDateUtils.formatShortDate(deliverable.dueDate),
                        if (sharePercent != null)
                          '${CourseEvaluationSummary.formatScore(sharePercent!)}%',
                      ].join(' • '),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onQuickGrade,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: hasGrade
                    ? const Color(0xFF10B981).withValues(alpha: 0.14)
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                hasGrade
                    ? '${CourseEvaluationSummary.formatScore(deliverable.grade!)} / $maxStr'
                    : 'Calificar',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: hasGrade
                      ? const Color(0xFF10B981)
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            padding: EdgeInsets.zero,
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
    );
  }
}
