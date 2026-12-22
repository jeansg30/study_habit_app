import 'package:material_ui/material_ui.dart';

import 'package:study_habit_app/config/app_theme.dart';
import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/widgets/color_picker_row.dart';

class CourseFormResult {
  const CourseFormResult({required this.name, required this.colorHex});

  final String name;
  final String colorHex;
}

/// Diálogo para crear o editar un curso (solo nombre y color).
class CourseFormDialog extends StatefulWidget {
  const CourseFormDialog({super.key, this.existing});

  final Course? existing;

  static Future<CourseFormResult?> show(
    BuildContext context, {
    Course? existing,
  }) {
    return showDialog<CourseFormResult>(
      context: context,
      builder: (_) => CourseFormDialog(existing: existing),
    );
  }

  @override
  State<CourseFormDialog> createState() => _CourseFormDialogState();
}

class _CourseFormDialogState extends State<CourseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _colorHex;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _colorHex = widget.existing?.colorHex ??
        colorToHex(AppTheme.presetColors.first);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      CourseFormResult(
        name: _nameController.text.trim(),
        colorHex: _colorHex,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;

    return AlertDialog(
      title: Text(isEditing ? 'Editar curso' : 'Nuevo curso'),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nombre del curso',
                  hintText: 'Ej. Cálculo II, Diseño UX',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa un nombre para el curso.';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 18),
              Text(
                'Color identificativo',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 10),
              ColorPickerRow(
                selectedColorHex: _colorHex,
                onChanged: (hex) => setState(() => _colorHex = hex),
              ),
            ],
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
          child: Text(isEditing ? 'Guardar' : 'Crear curso'),
        ),
      ],
    );
  }
}
