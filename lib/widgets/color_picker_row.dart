import 'package:material_ui/material_ui.dart';
import 'package:study_habit_app/config/app_theme.dart';

/// Selector visual de colores predefinidos para cursos y hábitos.
class ColorPickerRow extends StatelessWidget {
  const ColorPickerRow({
    super.key,
    required this.selectedColorHex,
    required this.onChanged,
  });

  final String selectedColorHex;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final selectedColor = parseHexColor(selectedColorHex);

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: AppTheme.presetColors.map((color) {
        final isSelected = color.toARGB32() == selectedColor.toARGB32();
        return InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => onChanged(colorToHex(color)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected
                    ? Theme.of(context).colorScheme.onSurface
                    : Colors.transparent,
                width: 2.5,
              ),
            ),
            child: isSelected
                ? const Icon(Icons.check, size: 18, color: Colors.white)
                : null,
          ),
        );
      }).toList(),
    );
  }
}
