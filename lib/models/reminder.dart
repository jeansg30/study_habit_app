/// Recordatorio libre con fecha y hora para envío automático por Telegram.
class Reminder {
  const Reminder({
    required this.id,
    required this.userId,
    required this.title,
    required this.notes,
    required this.remindAt,
    required this.isCompleted,
    this.sentAt,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final String notes;
  final DateTime remindAt;
  final bool isCompleted;
  final DateTime? sentAt;
  final DateTime createdAt;

  bool get isOverdue => !isCompleted && remindAt.isBefore(DateTime.now());

  factory Reminder.fromMap(Map<String, dynamic> map) {
    return Reminder(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      title: map['title'] as String,
      notes: (map['notes'] as String?) ?? '',
      remindAt: DateTime.parse(map['remind_at'] as String).toLocal(),
      isCompleted: (map['is_completed'] as bool?) ?? false,
      sentAt: map['sent_at'] != null
          ? DateTime.parse(map['sent_at'] as String).toLocal()
          : null,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toInsertMap(String userId) {
    return {
      'user_id': userId,
      'title': title.trim(),
      'notes': notes.trim(),
      'remind_at': remindAt.toUtc().toIso8601String(),
      'is_completed': isCompleted,
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'title': title.trim(),
      'notes': notes.trim(),
      'remind_at': remindAt.toUtc().toIso8601String(),
      'is_completed': isCompleted,
    };
  }

  Reminder copyWith({
    String? id,
    String? userId,
    String? title,
    String? notes,
    DateTime? remindAt,
    bool? isCompleted,
    DateTime? sentAt,
    DateTime? createdAt,
  }) {
    return Reminder(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      remindAt: remindAt ?? this.remindAt,
      isCompleted: isCompleted ?? this.isCompleted,
      sentAt: sentAt ?? this.sentAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
