import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/course_evaluation_summary.dart';
import 'package:study_habit_app/models/course_rubric.dart';
import 'package:study_habit_app/models/deliverable.dart';

class DeliverableFormResult {
  const DeliverableFormResult({
    required this.courseId,
    required this.rubricId,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.grade,
    required this.isCompleted,
  });

  final String courseId;
  final String? rubricId;
  final String title;
  final String description;
  final DateTime dueDate;
  final double? grade;
  final bool isCompleted;
}

/// Diálogo para crear o editar un entregable con rubro de malla y nota opcional.
class DeliverableFormDialog extends StatefulWidget {
  const DeliverableFormDialog({
    super.key,
    required this.courses,
    required this.rubricsLoader,
    this.institutionLabelLoader,
    required this.initialDate,
    this.initialCourseId,
    this.initialRubricId,
    this.existing,
  });

  final List<Course> courses;
  final List<CourseRubric> Function(String courseId) rubricsLoader;
  final String? Function(Course course)? institutionLabelLoader;
  final DateTime initialDate;
  final String? initialCourseId;
  final String? initialRubricId;
  final Deliverable? existing;

  static Future<DeliverableFormResult?> show(
    BuildContext context, {
    required List<Course> courses,
    required List<CourseRubric> Function(String courseId) rubricsLoader,
    String? Function(Course course)? institutionLabelLoader,
    required DateTime initialDate,
    String? initialCourseId,
    String? initialRubricId,
    Deliverable? existing,
  }) {
    return showDialog<DeliverableFormResult>(
      context: context,
      builder: (_) => DeliverableFormDialog(
        courses: courses,
        rubricsLoader: rubricsLoader,
        institutionLabelLoader: institutionLabelLoader,
        initialDate: initialDate,
        initialCourseId: initialCourseId,
        initialRubricId: initialRubricId,
        existing: existing,
      ),
    );
  }

  @override
  State<DeliverableFormDialog> createState() => _DeliverableFormDialogState();
}

class _DeliverableFormDialogState extends State<DeliverableFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _gradeController;
  late String _selectedCourseId;
  String? _selectedRubricId;
  late DateTime _dueDate;
  late bool _isCompleted;

  Course get _selectedCourse => widget.courses.firstWhere(
        (c) => c.id == _selectedCourseId,
        orElse: () => widget.courses.first,
      );

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.existing?.title ?? '');
    _descriptionController =
        TextEditingController(text: widget.existing?.description ?? '');
    _gradeController = TextEditingController(
      text: widget.existing?.grade != null
          ? CourseEvaluationSummary.formatScore(widget.existing!.grade!)
          : '',
    );

    final candidateCourseId =
        widget.existing?.courseId ?? widget.initialCourseId;
    if (candidateCourseId != null &&
        widget.courses.any((c) => c.id == candidateCourseId)) {
      _selectedCourseId = candidateCourseId;
    } else {
      _selectedCourseId = widget.courses.first.id;
    }

    final rubrics = widget.rubricsLoader(_selectedCourseId);
    final candidateRubricId =
        widget.existing?.rubricId ?? widget.initialRubricId;
    _selectedRubricId = candidateRubricId != null &&
            rubrics.any((r) => r.id == candidateRubricId)
        ? candidateRubricId
        : null;

    _dueDate = AppDateUtils.dateOnly(
      widget.existing?.dueDate ?? widget.initialDate,
    );
    _isCompleted = widget.existing?.isCompleted ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _gradeController.dispose();
    super.dispose();
  }

  double? _parseGrade(String raw) {
    final cleaned = raw.trim().replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('es'),
    );
    if (picked != null) {
      setState(() => _dueDate = AppDateUtils.dateOnly(picked));
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final grade = _parseGrade(_gradeController.text);
    final completed =
        widget.existing == null && grade != null ? true : _isCompleted;

    Navigator.of(context).pop(
      DeliverableFormResult(
        courseId: _selectedCourseId,
        rubricId: _selectedRubricId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        dueDate: _dueDate,
        grade: grade,
        isCompleted: completed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final rubrics = widget.rubricsLoader(_selectedCourseId);
    final selectedCourse = _selectedCourse;
    final maxLabel = CourseEvaluationSummary.formatScore(selectedCourse.maxGrade);
    final numFormatter = FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'));

    return AlertDialog(
      title: Text(isEditing ? 'Editar entregable' : 'Nuevo entregable'),
      content: SizedBox(
        width: 430,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _selectedCourseId,
                  decoration: const InputDecoration(labelText: 'Curso'),
                  items: widget.courses.map((course) {
                    final instTag =
                        widget.institutionLabelLoader?.call(course);
                    final label = instTag != null && instTag.isNotEmpty
                        ? '${course.name} ($instTag)'
                        : course.name;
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
                          Flexible(
                            child: Text(
                              label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null && value != _selectedCourseId) {
                      setState(() {
                        _selectedCourseId = value;
                        _selectedRubricId = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String?>(
                  key: ValueKey(_selectedCourseId),
                  initialValue: _selectedRubricId,
                  decoration: InputDecoration(
                    labelText: 'Rubro de la malla (opcional)',
                    helperText: rubrics.isEmpty
                        ? 'Puedes agregar rubros (%) dentro de "Malla y notas" del curso.'
                        : null,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Sin rubro asignado'),
                    ),
                    ...rubrics.map((rubric) {
                      final w = CourseEvaluationSummary.formatScore(
                        rubric.weightPercent,
                      );
                      return DropdownMenuItem<String?>(
                        value: rubric.id,
                        child: Text(
                          '${rubric.name} ($w%)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedRubricId = value);
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Título',
                    hintText: 'Ej. Ensayo capítulo 3, Parcial 1',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa un título.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                    hintText: 'Notas, temas o enlaces relevantes',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Fecha de entrega',
                            suffixIcon: Icon(Icons.calendar_today_outlined),
                          ),
                          child: Text(AppDateUtils.formatShortDate(_dueDate)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _gradeController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [numFormatter],
                        decoration: InputDecoration(
                          labelText: 'Nota (0–$maxLabel)',
                          hintText: 'Opcional',
                        ),
                        validator: (value) {
                          final raw = value?.trim() ?? '';
                          if (raw.isEmpty) return null;
                          final parsed = _parseGrade(raw);
                          if (parsed == null || parsed < 0) {
                            return 'Inválida';
                          }
                          if (parsed > selectedCourse.maxGrade) {
                            return 'Máx $maxLabel';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _isCompleted,
                  title: const Text('Marcar como completado'),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (val) {
                    setState(() => _isCompleted = val ?? false);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Guardar' : 'Agregar'),
        ),
      ],
    );
  }
}
