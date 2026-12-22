import 'package:flutter/foundation.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/habit.dart';
import 'package:study_habit_app/models/habit_log.dart';
import 'package:study_habit_app/services/supabase_service.dart';

/// Estadística diaria de cumplimiento global de hábitos para la gráfica de 7 días.
class HabitDayStat {
  const HabitDayStat({
    required this.date,
    required this.completedCount,
    required this.totalHabits,
  });

  final DateTime date;
  final int completedCount;
  final int totalHabits;

  double get percentage =>
      totalHabits == 0 ? 0 : (completedCount / totalHabits) * 100.0;
}

/// Estado para hábitos contables, progreso diario, rachas y tendencia semanal.
class HabitProvider extends ChangeNotifier {
  HabitProvider(this._service);

  final SupabaseService _service;

  List<Habit> _habits = [];
  // Clave compuesta "<habitId>|<yyyy-MM-dd>" para acceso O(1).
  final Map<String, HabitLog> _logsByKey = {};
  bool _isLoading = false;
  String? _errorMessage;

  List<Habit> get habits => List.unmodifiable(_habits);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String _key(String habitId, DateTime date) =>
      '$habitId|${AppDateUtils.toIsoDate(date)}';

  Habit? habitById(String? id) {
    if (id == null) return null;
    for (final habit in _habits) {
      if (habit.id == id) return habit;
    }
    return null;
  }

  int countForHabitOnDate(String habitId, DateTime date) {
    return _logsByKey[_key(habitId, date)]?.currentCount ?? 0;
  }

  int todayCount(String habitId) => countForHabitOnDate(habitId, DateTime.now());

  bool isHabitCompletedOnDate(Habit habit, DateTime date) {
    return countForHabitOnDate(habit.id, date) >= habit.targetCount;
  }

  int get completedHabitsTodayCount {
    final today = AppDateUtils.dateOnly(DateTime.now());
    return _habits.where((h) => isHabitCompletedOnDate(h, today)).length;
  }

  double get todayCompletionPercentage {
    if (_habits.isEmpty) return 0;
    return (completedHabitsTodayCount / _habits.length) * 100.0;
  }

  /// Calcula la racha actual (días seguidos cumpliendo `targetCount`).
  /// Si el día de hoy aún no se ha completado, conserva la racha acumulada
  /// hasta ayer para no mostrar 0 antes de terminar el día actual.
  int streakForHabit(Habit habit) {
    final today = AppDateUtils.dateOnly(DateTime.now());
    var streak = 0;

    DateTime cursor;
    if (isHabitCompletedOnDate(habit, today)) {
      streak = 1;
      cursor = today.subtract(const Duration(days: 1));
    } else {
      cursor = today.subtract(const Duration(days: 1));
    }

    // Límite razonable de seguridad sobre el historial cargado.
    for (var i = 0; i < 365; i++) {
      if (isHabitCompletedOnDate(habit, cursor)) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  /// Tendencia de los últimos 7 días (desde hace 6 días hasta hoy).
  List<HabitDayStat> last7DaysCompletionTrend() {
    final today = AppDateUtils.dateOnly(DateTime.now());
    final stats = <HabitDayStat>[];

    for (var offset = 6; offset >= 0; offset--) {
      final day = today.subtract(Duration(days: offset));
      // Solo contar hábitos que ya existían en esa fecha o en general si se crearon hoy.
      final activeHabits = _habits.where((h) {
        final createdDate = AppDateUtils.dateOnly(h.createdAt);
        return !createdDate.isAfter(day);
      }).toList();

      final total = activeHabits.isNotEmpty ? activeHabits.length : _habits.length;
      final completed = activeHabits
          .where((h) => isHabitCompletedOnDate(h, day))
          .length;

      stats.add(
        HabitDayStat(
          date: day,
          completedCount: completed,
          totalHabits: total,
        ),
      );
    }

    return stats;
  }

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Cargamos últimos 90 días de registros para soportar rachas y gráfica semanal.
      final since = AppDateUtils.dateOnly(
        DateTime.now().subtract(const Duration(days: 90)),
      );
      final results = await Future.wait([
        _service.fetchHabits(),
        _service.fetchHabitLogs(since: since),
      ]);
      _habits = results[0] as List<Habit>;
      final logs = results[1] as List<HabitLog>;
      _logsByKey.clear();
      for (final log in logs) {
        _logsByKey[_key(log.habitId, log.logDate)] = log;
      }
    } catch (e) {
      _errorMessage = 'No se pudieron cargar los hábitos: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addHabit({
    required String name,
    required String colorHex,
    required int targetCount,
    required String unit,
  }) async {
    try {
      final created = await _service.createHabit(
        name: name,
        colorHex: colorHex,
        targetCount: targetCount,
        unit: unit,
      );
      _habits = [..._habits, created];
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al crear el hábito: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateHabit(Habit habit) async {
    try {
      final updated = await _service.updateHabit(habit);
      _habits = _habits
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al actualizar el hábito: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteHabit(String habitId) async {
    try {
      await _service.deleteHabit(habitId);
      _habits = _habits.where((h) => h.id != habitId).toList();
      _logsByKey.removeWhere((_, log) => log.habitId == habitId);
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al eliminar el hábito: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> incrementToday(Habit habit) async {
    final current = todayCount(habit.id);
    await _setCountForDate(habit.id, DateTime.now(), current + 1);
  }

  Future<void> decrementToday(Habit habit) async {
    final current = todayCount(habit.id);
    if (current <= 0) return;
    await _setCountForDate(habit.id, DateTime.now(), current - 1);
  }

  Future<void> _setCountForDate(
    String habitId,
    DateTime date,
    int newCount,
  ) async {
    final normalizedDate = AppDateUtils.dateOnly(date);
    final key = _key(habitId, normalizedDate);
    final previous = _logsByKey[key];

    // Actualización optimista para respuesta inmediata en UI.
    _logsByKey[key] = HabitLog(
      id: previous?.id ?? 'temp-$key',
      userId: previous?.userId ?? '',
      habitId: habitId,
      logDate: normalizedDate,
      currentCount: newCount,
    );
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = await _service.upsertHabitLog(
        habitId: habitId,
        logDate: normalizedDate,
        currentCount: newCount,
      );
      _logsByKey[key] = saved;
      notifyListeners();
    } catch (e) {
      if (previous != null) {
        _logsByKey[key] = previous;
      } else {
        _logsByKey.remove(key);
      }
      _errorMessage = 'No se pudo guardar el avance del hábito: $e';
      notifyListeners();
    }
  }

  void clear() {
    _habits = [];
    _logsByKey.clear();
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}
