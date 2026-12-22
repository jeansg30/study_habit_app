import 'package:study_habit_app/config/date_utils.dart';

/// Modelo de entregable académico vinculado a un curso, rubro opcional y nota.
class Deliverable {
  const Deliverable({
    required this.id,
    required this.userId,
    required this.courseId,
    this.rubricId,
    required this.title,
    required this.description,
    required this.dueDate,
    this.grade,
    required this.isCompleted,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String courseId;
  final String? rubricId;
  final String title;
  final String description;
  final DateTime dueDate;
  final double? grade;
  final bool isCompleted;
  final DateTime createdAt;

  factory Deliverable.fromMap(Map<String, dynamic> map) {
    return Deliverable(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      courseId: map['course_id'] as String,
      rubricId: map['rubric_id'] as String?,
      title: map['title'] as String,
      description: (map['description'] as String?) ?? '',
      dueDate: AppDateUtils.parseDateOnly(map['due_date'] as String),
      grade: (map['grade'] as num?)?.toDouble(),
      isCompleted: (map['is_completed'] as bool?) ?? false,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toInsertMap(String userId) {
    return {
      'user_id': userId,
      'course_id': courseId,
      'rubric_id': rubricId,
      'title': title.trim(),
      'description': description.trim(),
      'due_date': AppDateUtils.toIsoDate(dueDate),
      'grade': grade,
      'is_completed': isCompleted,
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'course_id': courseId,
      'rubric_id': rubricId,
      'title': title.trim(),
      'description': description.trim(),
      'due_date': AppDateUtils.toIsoDate(dueDate),
      'grade': grade,
      'is_completed': isCompleted,
    };
  }

  Deliverable copyWith({
    String? id,
    String? userId,
    String? courseId,
    String? rubricId,
    bool clearRubricId = false,
    String? title,
    String? description,
    DateTime? dueDate,
    double? grade,
    bool clearGrade = false,
    bool? isCompleted,
    DateTime? createdAt,
  }) {
    return Deliverable(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      courseId: courseId ?? this.courseId,
      rubricId: clearRubricId ? null : (rubricId ?? this.rubricId),
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      grade: clearGrade ? null : (grade ?? this.grade),
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
