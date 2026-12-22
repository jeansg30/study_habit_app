import 'package:study_habit_app/config/date_utils.dart';

/// Registro diario de avance para un hábito específico.
class HabitLog {
  const HabitLog({
    required this.id,
    required this.userId,
    required this.habitId,
    required this.logDate,
    required this.currentCount,
  });

  final String id;
  final String userId;
  final String habitId;
  final DateTime logDate;
  final int currentCount;

  factory HabitLog.fromMap(Map<String, dynamic> map) {
    return HabitLog(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      habitId: map['habit_id'] as String,
      logDate: AppDateUtils.parseDateOnly(map['log_date'] as String),
      currentCount: (map['current_count'] as int?) ?? 0,
    );
  }

  HabitLog copyWith({
    String? id,
    String? userId,
    String? habitId,
    DateTime? logDate,
    int? currentCount,
  }) {
    return HabitLog(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      habitId: habitId ?? this.habitId,
      logDate: logDate ?? this.logDate,
      currentCount: currentCount ?? this.currentCount,
    );
  }
}
