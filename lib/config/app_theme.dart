import 'package:material_ui/material_ui.dart';

/// Identificadores de los temas de apariencia disponibles en la app.
enum AppThemeId {
  systemAuto,
  indigoLight,
  deepDark,
  oledBlack,
  emeraldForest,
  oceanBlue,
  warmSunset,
  lavenderRose,
}

/// Definición visual de un tema curado Material 3.
class AppThemePreset {
  const AppThemePreset({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.brightness,
    required this.seedColor,
    required this.scaffoldBg,
    required this.cardBg,
    required this.inputBg,
    required this.navBg,
    required this.icon,
    required this.swatchColors,
  });

  final AppThemeId id;
  final String name;
  final String subtitle;
  final Brightness brightness;
  final Color seedColor;
  final Color scaffoldBg;
  final Color cardBg;
  final Color inputBg;
  final Color navBg;
  final IconData icon;
  final List<Color> swatchColors;
}

/// Paleta curada y galería de temas Material 3.
class AppTheme {
  static const Color seedColor = Color(0xFF4F46E5);

  /// Colores disponibles para instituciones, cursos y hábitos.
  static const List<Color> presetColors = [
    Color(0xFF4F46E5), // Índigo
    Color(0xFF0EA5E9), // Celeste
    Color(0xFF10B981), // Esmeralda
    Color(0xFFF59E0B), // Ámbar
    Color(0xFFEF4444), // Coral/Rojo
    Color(0xFFEC4899), // Rosa
    Color(0xFF8B5CF6), // Violeta
    Color(0xFF14B8A6), // Turquesa
    Color(0xFFF97316), // Naranja
    Color(0xFF64748B), // Pizarra
  ];

  /// 7 temas curados listos para elegir.
  static const List<AppThemePreset> presets = [
    AppThemePreset(
      id: AppThemeId.indigoLight,
      name: 'Índigo Claro',
      subtitle: 'Limpio, académico y luminoso',
      brightness: Brightness.light,
      seedColor: Color(0xFF4F46E5),
      scaffoldBg: Color(0xFFF8FAFC),
      cardBg: Color(0xFFFFFFFF),
      inputBg: Color(0xFFF1F5F9),
      navBg: Color(0xFFFFFFFF),
      icon: Icons.wb_sunny_outlined,
      swatchColors: [Color(0xFF4F46E5), Color(0xFF818CF8), Color(0xFFF8FAFC)],
    ),
    AppThemePreset(
      id: AppThemeId.deepDark,
      name: 'Noche Profunda',
      subtitle: 'Oscuro equilibrado para estudio nocturno',
      brightness: Brightness.dark,
      seedColor: Color(0xFF6366F1),
      scaffoldBg: Color(0xFF0B0F17),
      cardBg: Color(0xFF121824),
      inputBg: Color(0xFF171E2C),
      navBg: Color(0xFF121824),
      icon: Icons.dark_mode_outlined,
      swatchColors: [Color(0xFF6366F1), Color(0xFF121824), Color(0xFF0B0F17)],
    ),
    AppThemePreset(
      id: AppThemeId.oledBlack,
      name: 'Negro OLED',
      subtitle: 'Negro puro para pantallas iPhone OLED',
      brightness: Brightness.dark,
      seedColor: Color(0xFF818CF8),
      scaffoldBg: Color(0xFF000000),
      cardBg: Color(0xFF0D0F14),
      inputBg: Color(0xFF141821),
      navBg: Color(0xFF050608),
      icon: Icons.contrast_rounded,
      swatchColors: [Color(0xFF818CF8), Color(0xFF0D0F14), Color(0xFF000000)],
    ),
    AppThemePreset(
      id: AppThemeId.emeraldForest,
      name: 'Bosque Esmeralda',
      subtitle: 'Calma profunda con acentos verdes',
      brightness: Brightness.dark,
      seedColor: Color(0xFF10B981),
      scaffoldBg: Color(0xFF071510),
      cardBg: Color(0xFF0E221B),
      inputBg: Color(0xFF142D24),
      navBg: Color(0xFF0B1C16),
      icon: Icons.park_outlined,
      swatchColors: [Color(0xFF10B981), Color(0xFF0E221B), Color(0xFF071510)],
    ),
    AppThemePreset(
      id: AppThemeId.oceanBlue,
      name: 'Océano Atlántico',
      subtitle: 'Claro, fresco y enfocado',
      brightness: Brightness.light,
      seedColor: Color(0xFF0284C7),
      scaffoldBg: Color(0xFFF0F9FF),
      cardBg: Color(0xFFFFFFFF),
      inputBg: Color(0xFFE0F2FE),
      navBg: Color(0xFFFFFFFF),
      icon: Icons.waves_rounded,
      swatchColors: [Color(0xFF0284C7), Color(0xFF38BDF8), Color(0xFFF0F9FF)],
    ),
    AppThemePreset(
      id: AppThemeId.warmSunset,
      name: 'Atardecer Cálido',
      subtitle: 'Tonos papel y ámbar suaves a la vista',
      brightness: Brightness.light,
      seedColor: Color(0xFFEA580C),
      scaffoldBg: Color(0xFFFFFBF5),
      cardBg: Color(0xFFFFFFFF),
      inputBg: Color(0xFFFFF2E2),
      navBg: Color(0xFFFFFDF9),
      icon: Icons.wb_twilight_rounded,
      swatchColors: [Color(0xFFEA580C), Color(0xFFF59E0B), Color(0xFFFFFBF5)],
    ),
    AppThemePreset(
      id: AppThemeId.lavenderRose,
      name: 'Lavanda & Rosé',
      subtitle: 'Estética ciruela y rosa vibrante',
      brightness: Brightness.dark,
      seedColor: Color(0xFFEC4899),
      scaffoldBg: Color(0xFF160D18),
      cardBg: Color(0xFF221426),
      inputBg: Color(0xFF2D1B32),
      navBg: Color(0xFF1D1021),
      icon: Icons.auto_awesome_outlined,
      swatchColors: [Color(0xFFEC4899), Color(0xFFA855F7), Color(0xFF160D18)],
    ),
  ];

  static AppThemePreset presetById(AppThemeId id) {
    return presets.firstWhere(
      (preset) => preset.id == id,
      orElse: () => presets.first,
    );
  }

  static ThemeData buildTheme(AppThemePreset preset) {
    final isDark = preset.brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: preset.seedColor,
      brightness: preset.brightness,
    );

    final borderAlpha = isDark ? 0.34 : 0.55;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: preset.scaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: preset.scaffoldBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: preset.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: borderAlpha),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: preset.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: preset.cardBg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: preset.inputBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(
              alpha: isDark ? 0.45 : 0.7,
            ),
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: preset.navBg,
        elevation: 0,
        indicatorColor: colorScheme.primaryContainer,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: preset.navBg,
        indicatorColor: colorScheme.primaryContainer,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  static ThemeData light() => buildTheme(presetById(AppThemeId.indigoLight));

  static ThemeData dark() => buildTheme(presetById(AppThemeId.deepDark));
}

/// Convierte un string hexadecimal (`#4F46E5` o `4F46E5`) en [Color].
Color parseHexColor(String hex, {Color fallback = AppTheme.seedColor}) {
  final cleaned = hex.replaceAll('#', '').trim();
  if (cleaned.length == 6) {
    final value = int.tryParse('FF$cleaned', radix: 16);
    if (value != null) return Color(value);
  } else if (cleaned.length == 8) {
    final value = int.tryParse(cleaned, radix: 16);
    if (value != null) return Color(value);
  }
  return fallback;
}

/// Convierte un [Color] en formato hexadecimal `#RRGGBB`.
String colorToHex(Color color) {
  final rgb = color.toARGB32() & 0x00FFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}
