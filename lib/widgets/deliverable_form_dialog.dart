import 'package:material_ui/material_ui.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/deliverable.dart';

class DeliverableFormResult {
  const DeliverableFormResult({
    required this.courseId,
    required this.title,
    required this.description,
    required this.dueDate,
  });

  final String courseId;
  final String title;
  final String description;
  final DateTime dueDate;
}

/// Diálogo para crear o editar un entregable asociado a un curso.
class DeliverableFormDialog extends StatefulWidget {
  const DeliverableFormDialog({
    super.key,
    required this.courses,
    required this.initialDate,
    this.existing,
  });

  final List<Course> courses;
  final DateTime initialDate;
  final Deliverable? existing;

  static Future<DeliverableFormResult?> show(
    BuildContext context, {
    required List<Course> courses,
    required DateTime initialDate,
    Deliverable? existing,
  }) {
    return showDialog<DeliverableFormResult>(
      context: context,
      builder: (_) => DeliverableFormDialog(
        courses: courses,
        initialDate: initialDate,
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
  late String _selectedCourseId;
  late DateTime _dueDate;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.existing?.title ?? '');
    _descriptionController =
        TextEditingController(text: widget.existing?.description ?? '');
    _selectedCourseId =
        widget.existing?.courseId ?? widget.courses.first.id;
    _dueDate = AppDateUtils.dateOnly(
      widget.existing?.dueDate ?? widget.initialDate,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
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
    Navigator.of(context).pop(
      DeliverableFormResult(
        courseId: _selectedCourseId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        dueDate: _dueDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;

    return AlertDialog(
      title: Text(isEditing ? 'Editar entregable' : 'Nuevo entregable'),
      content: SizedBox(
        width: 420,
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
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedCourseId = value);
                    }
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
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                    hintText: 'Notas, temas o enlaces relevantes',
                  ),
                ),
                const SizedBox(height: 14),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Fecha de entrega',
                      suffixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                    child: Text(AppDateUtils.formatLongDate(_dueDate)),
                  ),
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
