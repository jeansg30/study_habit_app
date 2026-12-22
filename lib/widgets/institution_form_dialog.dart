import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:study_habit_app/config/app_theme.dart';
import 'package:study_habit_app/models/course_evaluation_summary.dart';
import 'package:study_habit_app/models/institution.dart';
import 'package:study_habit_app/widgets/color_picker_row.dart';

class InstitutionFormResult {
  const InstitutionFormResult({
    required this.name,
    required this.shortName,
    required this.termLabel,
    required this.colorHex,
    required this.maxGrade,
    required this.minPassingGrade,
  });

  final String name;
  final String shortName;
  final String termLabel;
  final String colorHex;
  final double maxGrade;
  final double minPassingGrade;
}

/// Diálogo para crear o editar una institución educativa y su escala por defecto.
class InstitutionFormDialog extends StatefulWidget {
  const InstitutionFormDialog({super.key, this.existing});

  final Institution? existing;

  static Future<InstitutionFormResult?> show(
    BuildContext context, {
    Institution? existing,
  }) {
    return showDialog<InstitutionFormResult>(
      context: context,
      builder: (_) => InstitutionFormDialog(existing: existing),
    );
  }

  @override
  State<InstitutionFormDialog> createState() => _InstitutionFormDialogState();
}

class _InstitutionFormDialogState extends State<InstitutionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _shortNameController;
  late final TextEditingController _termController;
  late final TextEditingController _maxGradeController;
  late final TextEditingController _minPassController;
  late String _colorHex;

  static const _scalePresets = <({String label, double max, double pass})>[
    (label: '0–100 (aprueba 70)', max: 100, pass: 70),
    (label: '0–20 (aprueba 11)', max: 20, pass: 11),
    (label: '0–10 (aprueba 6)', max: 10, pass: 6),
  ];

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.existing?.name ?? '');
    _shortNameController =
        TextEditingController(text: widget.existing?.shortName ?? '');
    _termController =
        TextEditingController(text: widget.existing?.termLabel ?? '');
    _maxGradeController = TextEditingController(
      text: CourseEvaluationSummary.formatScore(
        widget.existing?.maxGrade ?? 100,
      ),
    );
    _minPassController = TextEditingController(
      text: CourseEvaluationSummary.formatScore(
        widget.existing?.minPassingGrade ?? 70,
      ),
    );
    _colorHex = widget.existing?.colorHex ??
        colorToHex(AppTheme.presetColors[1]);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _shortNameController.dispose();
    _termController.dispose();
    _maxGradeController.dispose();
    _minPassController.dispose();
    super.dispose();
  }

  double? _parseNum(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.'));

  void _applyPreset(double max, double pass) {
    setState(() {
      _maxGradeController.text = CourseEvaluationSummary.formatScore(max);
      _minPassController.text = CourseEvaluationSummary.formatScore(pass);
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final maxGrade = _parseNum(_maxGradeController.text) ?? 100.0;
    final minPass = _parseNum(_minPassController.text) ?? 70.0;

    Navigator.of(context).pop(
      InstitutionFormResult(
        name: _nameController.text.trim(),
        shortName: _shortNameController.text.trim(),
        termLabel: _termController.text.trim(),
        colorHex: _colorHex,
        maxGrade: maxGrade,
        minPassingGrade: minPass,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.existing != null;
    final numFormatter = FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'));

    return AlertDialog(
      title: Text(isEditing ? 'Editar institución' : 'Nueva institución'),
      content: SizedBox(
        width: 420,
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
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la institución',
                    hintText: 'Ej. Universidad de Costa Rica, Instituto de Idiomas',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa el nombre de la institución.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _shortNameController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Siglas / Tipo',
                          hintText: 'Ej. UCR, TEC',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _termController,
                        decoration: const InputDecoration(
                          labelText: 'Ciclo / Periodo',
                          hintText: 'Ej. 2026-II',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Escala de calificación por defecto',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _scalePresets.map((preset) {
                    return ActionChip(
                      label: Text(preset.label),
                      onPressed: () => _applyPreset(preset.max, preset.pass),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _maxGradeController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [numFormatter],
                        decoration: const InputDecoration(
                          labelText: 'Nota máxima',
                          hintText: '100',
                        ),
                        validator: (value) {
                          final v = _parseNum(value ?? '');
                          if (v == null || v <= 0) {
                            return 'Mayor a 0';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _minPassController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [numFormatter],
                        decoration: const InputDecoration(
                          labelText: 'Mínimo aprobar',
                          hintText: '70',
                        ),
                        validator: (value) {
                          final pass = _parseNum(value ?? '');
                          final max = _parseNum(_maxGradeController.text);
                          if (pass == null || pass <= 0) {
                            return 'Mayor a 0';
                          }
                          if (max != null && pass > max) {
                            return 'Máx ${CourseEvaluationSummary.formatScore(max)}';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Color identificativo',
                  style: theme.textTheme.labelLarge,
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
          child: Text(isEditing ? 'Guardar' : 'Crear institución'),
        ),
      ],
    );
  }
}
