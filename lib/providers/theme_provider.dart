import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:study_habit_app/config/app_theme.dart';

/// Gestiona la galería de temas curados y persiste la selección localmente.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({AppThemeId initialTheme = AppThemeId.systemAuto})
      : _selectedThemeId = initialTheme {
    _loadSavedTheme();
  }

  static const String _prefsKey = 'app_theme_id';

  AppThemeId _selectedThemeId;

  AppThemeId get selectedThemeId => _selectedThemeId;

  AppThemePreset? get activePreset => _selectedThemeId == AppThemeId.systemAuto
      ? null
      : AppTheme.presetById(_selectedThemeId);

  String get selectedThemeLabel =>
      activePreset?.name ?? 'Automático (Sistema)';

  ThemeMode get themeMode {
    final preset = activePreset;
    if (preset == null) return ThemeMode.system;
    return preset.brightness == Brightness.dark
        ? ThemeMode.dark
        : ThemeMode.light;
  }

  ThemeData get lightTheme {
    final preset = activePreset;
    if (preset != null && preset.brightness == Brightness.light) {
      return AppTheme.buildTheme(preset);
    }
    return AppTheme.light();
  }

  ThemeData get darkTheme {
    final preset = activePreset;
    if (preset != null && preset.brightness == Brightness.dark) {
      return AppTheme.buildTheme(preset);
    }
    return AppTheme.dark();
  }

  Future<void> _loadSavedTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedName = prefs.getString(_prefsKey);
      if (savedName == null) return;
      for (final value in AppThemeId.values) {
        if (value.name == savedName) {
          if (_selectedThemeId != value) {
            _selectedThemeId = value;
            notifyListeners();
          }
          return;
        }
      }
    } catch (_) {
      // En entornos de prueba sin canal de plataforma, conservar el tema actual.
    }
  }

  Future<void> selectTheme(AppThemeId id) async {
    if (_selectedThemeId == id) return;
    _selectedThemeId = id;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, id.name);
    } catch (_) {
      // Ignorar fallo de persistencia silenciosamente.
    }
  }

  void cycleThemeMode() {
    final all = AppThemeId.values;
    final nextIndex = (all.indexOf(_selectedThemeId) + 1) % all.length;
    selectTheme(all[nextIndex]);
  }
}
