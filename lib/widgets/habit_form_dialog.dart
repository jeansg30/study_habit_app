import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:study_habit_app/config/app_theme.dart';
import 'package:study_habit_app/models/habit.dart';
import 'package:study_habit_app/widgets/color_picker_row.dart';

class HabitFormResult {
  const HabitFormResult({
    required this.name,
    required this.colorHex,
    required this.targetCount,
    required this.unit,
  });

  final String name;
  final String colorHex;
  final int targetCount;
  final String unit;
}

/// Diálogo para crear o editar un hábito con meta diaria numérica y unidad.
class HabitFormDialog extends StatefulWidget {
  const HabitFormDialog({super.key, this.existing});

  final Habit? existing;

  static Future<HabitFormResult?> show(
    BuildContext context, {
    Habit? existing,
  }) {
    return showDialog<HabitFormResult>(
      context: context,
      builder: (_) => HabitFormDialog(existing: existing),
    );
  }

  @override
  State<HabitFormDialog> createState() => _HabitFormDialogState();
}

class _HabitFormDialogState extends State<HabitFormDialog> {
  static const List<String> _unitSuggestions = [
    'veces',
    'vasos',
    'páginas',
    'minutos',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _targetController;
  late final TextEditingController _unitController;
  late String _colorHex;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _targetController = TextEditingController(
      text: (widget.existing?.targetCount ?? 1).toString(),
    );
    _unitController = TextEditingController(
      text: widget.existing?.unit ?? 'veces',
    );
    _colorHex = widget.existing?.colorHex ??
        colorToHex(AppTheme.presetColors[2]); // Esmeralda por defecto
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final target = int.tryParse(_targetController.text.trim()) ?? 1;
    Navigator.of(context).pop(
      HabitFormResult(
        name: _nameController.text.trim(),
        colorHex: _colorHex,
        targetCount: target,
        unit: _unitController.text.trim().isEmpty
            ? 'veces'
            : _unitController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;

    return AlertDialog(
      title: Text(isEditing ? 'Editar hábito' : 'Nuevo hábito'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del hábito',
                    hintText: 'Ej. Tomar agua, Leer, Repasar flashcards',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa un nombre para el hábito.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _targetController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Meta diaria',
                          hintText: '1',
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed <= 0) {
                            return 'Mínimo 1';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _unitController,
                        decoration: const InputDecoration(
                          labelText: 'Unidad',
                          hintText: 'vasos, páginas, min...',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa una unidad.';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _unitSuggestions.map((unit) {
                    return ActionChip(
                      label: Text(unit),
                      onPressed: () {
                        setState(() => _unitController.text = unit);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'Color',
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
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Guardar' : 'Crear hábito'),
        ),
      ],
    );
  }
}
