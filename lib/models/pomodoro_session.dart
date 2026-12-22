/// Registro de una sesión de Pomodoro completada.
class PomodoroSession {
  const PomodoroSession({
    required this.id,
    required this.userId,
    required this.durationMinutes,
    this.courseId,
    this.habitId,
    required this.completedAt,
  });

  final String id;
  final String userId;
  final int durationMinutes;
  final String? courseId;
  final String? habitId;
  final DateTime completedAt;

  factory PomodoroSession.fromMap(Map<String, dynamic> map) {
    return PomodoroSession(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      durationMinutes: (map['duration_minutes'] as int?) ?? 25,
      courseId: map['course_id'] as String?,
      habitId: map['habit_id'] as String?,
      completedAt: DateTime.parse(map['completed_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toInsertMap(String userId) {
    return {
      'user_id': userId,
      'duration_minutes': durationMinutes,
      'course_id': courseId,
      'habit_id': habitId,
      'completed_at': completedAt.toUtc().toIso8601String(),
    };
  }
}
