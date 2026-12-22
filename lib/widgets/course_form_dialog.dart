import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:study_habit_app/config/app_theme.dart';
import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/course_evaluation_summary.dart';
import 'package:study_habit_app/models/institution.dart';
import 'package:study_habit_app/widgets/color_picker_row.dart';

class CourseFormResult {
  const CourseFormResult({
    required this.name,
    required this.colorHex,
    required this.institutionId,
    required this.maxGrade,
    required this.minPassingGrade,
  });

  final String name;
  final String colorHex;
  final String? institutionId;
  final double maxGrade;
  final double minPassingGrade;
}

/// Diálogo para crear o editar un curso con institución opcional y escala de nota.
class CourseFormDialog extends StatefulWidget {
  const CourseFormDialog({
    super.key,
    required this.institutions,
    this.initialInstitutionId,
    this.existing,
  });

  final List<Institution> institutions;
  final String? initialInstitutionId;
  final Course? existing;

  static Future<CourseFormResult?> show(
    BuildContext context, {
    required List<Institution> institutions,
    String? initialInstitutionId,
    Course? existing,
  }) {
    return showDialog<CourseFormResult>(
      context: context,
      builder: (_) => CourseFormDialog(
        institutions: institutions,
        initialInstitutionId: initialInstitutionId,
        existing: existing,
      ),
    );
  }

  @override
  State<CourseFormDialog> createState() => _CourseFormDialogState();
}

class _CourseFormDialogState extends State<CourseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _maxGradeController;
  late final TextEditingController _minPassController;
  late String _colorHex;
  String? _selectedInstitutionId;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');

    final initialInstId = widget.existing != null
        ? widget.existing!.institutionId
        : widget.initialInstitutionId;
    final hasValidInst = initialInstId != null &&
        widget.institutions.any((i) => i.id == initialInstId);
    _selectedInstitutionId = hasValidInst ? initialInstId : null;

    Institution? selectedInst;
    if (_selectedInstitutionId != null) {
      selectedInst = widget.institutions
          .firstWhere((i) => i.id == _selectedInstitutionId);
    }

    final initialMax =
        widget.existing?.maxGrade ?? selectedInst?.maxGrade ?? 100.0;
    final initialPass = widget.existing?.minPassingGrade ??
        selectedInst?.minPassingGrade ??
        70.0;

    _maxGradeController = TextEditingController(
      text: CourseEvaluationSummary.formatScore(initialMax),
    );
    _minPassController = TextEditingController(
      text: CourseEvaluationSummary.formatScore(initialPass),
    );
    _colorHex = widget.existing?.colorHex ??
        colorToHex(AppTheme.presetColors.first);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _maxGradeController.dispose();
    _minPassController.dispose();
    super.dispose();
  }

  double? _parseNum(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.'));

  void _onInstitutionChanged(String? newId) {
    setState(() {
      _selectedInstitutionId = newId;
      // Al crear un curso nuevo, heredar la escala de la institución elegida.
      if (widget.existing == null && newId != null) {
        final inst =
            widget.institutions.firstWhere((element) => element.id == newId);
        _maxGradeController.text =
            CourseEvaluationSummary.formatScore(inst.maxGrade);
        _minPassController.text =
            CourseEvaluationSummary.formatScore(inst.minPassingGrade);
      }
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final maxGrade = _parseNum(_maxGradeController.text) ?? 100.0;
    final minPass = _parseNum(_minPassController.text) ?? 70.0;

    Navigator.of(context).pop(
      CourseFormResult(
        name: _nameController.text.trim(),
        colorHex: _colorHex,
        institutionId: _selectedInstitutionId,
        maxGrade: maxGrade,
        minPassingGrade: minPass,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final numFormatter = FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'));

    return AlertDialog(
      title: Text(isEditing ? 'Editar curso' : 'Nuevo curso'),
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
                const SizedBox(height: 14),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedInstitutionId,
                  decoration: const InputDecoration(
                    labelText: 'Institución educativa',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Sin institución (curso libre)'),
                    ),
                    ...widget.institutions.map((inst) {
                      return DropdownMenuItem<String?>(
                        value: inst.id,
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: inst.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                inst.displayTag,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  onChanged: _onInstitutionChanged,
                ),
                const SizedBox(height: 14),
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
                          labelText: 'Escala máx.',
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
                          labelText: 'Nota mínima',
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
