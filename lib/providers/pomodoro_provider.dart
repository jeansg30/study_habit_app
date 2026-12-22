import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/pomodoro_session.dart';
import 'package:study_habit_app/services/supabase_service.dart';

/// Tipo de entidad vinculada a una sesión Pomodoro.
enum PomodoroLinkType { none, course, habit }

/// Estado del temporizador Pomodoro y registro de sesiones en Supabase.
class PomodoroProvider extends ChangeNotifier {
  PomodoroProvider(this._service) {
    _remainingSeconds = _focusMinutes * 60;
  }

  final SupabaseService _service;

  List<PomodoroSession> _sessions = [];
  bool _isLoading = false;
  bool _isSavingSession = false;
  String? _errorMessage;
  String? _lastSavedNotice;

  // Configuración del temporizador
  int _focusMinutes = 25;
  int _breakMinutes = 5;
  bool _isFocusMode = true;
  bool _isRunning = false;
  late int _remainingSeconds;
  Timer? _timer;

  // Vinculación de la sesión actual
  PomodoroLinkType _linkType = PomodoroLinkType.none;
  String? _selectedCourseId;
  String? _selectedHabitId;

  List<PomodoroSession> get sessions => List.unmodifiable(_sessions);
  bool get isLoading => _isLoading;
  bool get isSavingSession => _isSavingSession;
  String? get errorMessage => _errorMessage;
  String? get lastSavedNotice => _lastSavedNotice;

  int get focusMinutes => _focusMinutes;
  int get breakMinutes => _breakMinutes;
  bool get isFocusMode => _isFocusMode;
  bool get isRunning => _isRunning;
  int get remainingSeconds => _remainingSeconds;

  PomodoroLinkType get linkType => _linkType;
  String? get selectedCourseId => _selectedCourseId;
  String? get selectedHabitId => _selectedHabitId;

  int get totalModeSeconds =>
      (_isFocusMode ? _focusMinutes : _breakMinutes) * 60;

  double get progress {
    final total = totalModeSeconds;
    if (total <= 0) return 0;
    return 1.0 - (_remainingSeconds / total).clamp(0.0, 1.0);
  }

  bool get isPristine => !_isRunning && _remainingSeconds == totalModeSeconds;

  /// Minutos totales de enfoque registrados en la semana actual (lunes a domingo).
  int get weeklyFocusMinutes {
    final now = DateTime.now();
    final weekStart = AppDateUtils.startOfWeek(now);
    final weekEnd = AppDateUtils.endOfWeek(now);

    return _sessions.where((s) {
      final date = AppDateUtils.dateOnly(s.completedAt);
      return !date.isBefore(weekStart) && !date.isAfter(weekEnd);
    }).fold(0, (sum, s) => sum + s.durationMinutes);
  }

  /// Minutos agrupados por `courseId` (solo sesiones vinculadas a cursos).
  Map<String, int> get minutesByCourse {
    final map = <String, int>{};
    for (final s in _sessions) {
      if (s.courseId != null) {
        map[s.courseId!] = (map[s.courseId!] ?? 0) + s.durationMinutes;
      }
    }
    return map;
  }

  /// Minutos agrupados por `habitId` (solo sesiones vinculadas a hábitos).
  Map<String, int> get minutesByHabit {
    final map = <String, int>{};
    for (final s in _sessions) {
      if (s.habitId != null) {
        map[s.habitId!] = (map[s.habitId!] ?? 0) + s.durationMinutes;
      }
    }
    return map;
  }

  /// Minutos de sesiones libres (sin curso ni hábito vinculado).
  int get freeFocusMinutes {
    return _sessions
        .where((s) => s.courseId == null && s.habitId == null)
        .fold(0, (sum, s) => sum + s.durationMinutes);
  }

  /// Cantidad de sesiones completadas esta semana (lunes a domingo).
  int get weeklySessionsCount {
    final now = DateTime.now();
    final weekStart = AppDateUtils.startOfWeek(now);
    final weekEnd = AppDateUtils.endOfWeek(now);

    return _sessions.where((s) {
      final date = AppDateUtils.dateOnly(s.completedAt);
      return !date.isBefore(weekStart) && !date.isAfter(weekEnd);
    }).length;
  }

  /// Tendencia diaria de minutos enfocados en los últimos [days] días.
  /// Si [allowedCourseIds] no es nulo, solo cuenta sesiones vinculadas a esos cursos.
  List<({DateTime date, int minutes})> dailyFocusTrend({
    required int days,
    Set<String>? allowedCourseIds,
  }) {
    final today = AppDateUtils.dateOnly(DateTime.now());
    final byDate = <String, int>{};

    for (final s in _sessions) {
      if (allowedCourseIds != null) {
        if (s.courseId == null || !allowedCourseIds.contains(s.courseId)) {
          continue;
        }
      }
      final key = AppDateUtils.toIsoDate(s.completedAt);
      byDate[key] = (byDate[key] ?? 0) + s.durationMinutes;
    }

    final result = <({DateTime date, int minutes})>[];
    for (var offset = days - 1; offset >= 0; offset--) {
      final day = today.subtract(Duration(days: offset));
      final key = AppDateUtils.toIsoDate(day);
      result.add((date: day, minutes: byDate[key] ?? 0));
    }
    return result;
  }

  Future<void> loadSessions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final since = DateTime.now().subtract(const Duration(days: 60));
      _sessions = await _service.fetchPomodoroSessions(since: since);
    } catch (e) {
      _errorMessage = 'No se pudieron cargar las sesiones Pomodoro: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setDurations({required int focusMinutes, required int breakMinutes}) {
    if (_isRunning) return;
    _focusMinutes = focusMinutes.clamp(1, 180);
    _breakMinutes = breakMinutes.clamp(1, 60);
    _remainingSeconds = totalModeSeconds;
    notifyListeners();
  }

  void setMode({required bool focusMode}) {
    if (_isRunning) return;
    _isFocusMode = focusMode;
    _remainingSeconds = totalModeSeconds;
    notifyListeners();
  }

  void setLink({
    required PomodoroLinkType type,
    String? courseId,
    String? habitId,
  }) {
    if (_isRunning) return;
    _linkType = type;
    _selectedCourseId = type == PomodoroLinkType.course ? courseId : null;
    _selectedHabitId = type == PomodoroLinkType.habit ? habitId : null;
    notifyListeners();
  }

  void start() {
    if (_isRunning) return;
    if (_remainingSeconds <= 0) {
      _remainingSeconds = totalModeSeconds;
    }
    _isRunning = true;
    _errorMessage = null;
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remainingSeconds > 1) {
        _remainingSeconds--;
        notifyListeners();
      } else {
        _remainingSeconds = 0;
        _handleTimerCompleted();
      }
    });
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _remainingSeconds = totalModeSeconds;
    notifyListeners();
  }

  void consumeSavedNotice() {
    _lastSavedNotice = null;
  }

  Future<void> _handleTimerCompleted() async {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;

    final completedFocus = _isFocusMode;
    final completedMinutes = _focusMinutes;
    final linkedCourseId =
        _linkType == PomodoroLinkType.course ? _selectedCourseId : null;
    final linkedHabitId =
        _linkType == PomodoroLinkType.habit ? _selectedHabitId : null;

    // Transición automática entre Enfoque y Descanso.
    _isFocusMode = !completedFocus;
    _remainingSeconds = totalModeSeconds;
    notifyListeners();

    if (!completedFocus) {
      _lastSavedNotice = '¡Descanso terminado! Listo para el siguiente enfoque.';
      notifyListeners();
      return;
    }

    _isSavingSession = true;
    notifyListeners();

    try {
      final saved = await _service.createPomodoroSession(
        durationMinutes: completedMinutes,
        courseId: linkedCourseId,
        habitId: linkedHabitId,
        completedAt: DateTime.now(),
      );
      _sessions = [saved, ..._sessions];
      _lastSavedNotice =
          'Sesión de $completedMinutes min guardada en Supabase.';
      _errorMessage = null;
    } catch (e) {
      _errorMessage =
          'Sesión terminada, pero no se pudo guardar en Supabase: $e';
    } finally {
      _isSavingSession = false;
      notifyListeners();
    }
  }

  void clear() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _isFocusMode = true;
    _remainingSeconds = _focusMinutes * 60;
    _sessions = [];
    _selectedCourseId = null;
    _selectedHabitId = null;
    _linkType = PomodoroLinkType.none;
    _errorMessage = null;
    _lastSavedNotice = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
