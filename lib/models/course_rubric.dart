/// Rubro o categoría de evaluación dentro de la malla de un curso.
class CourseRubric {
  const CourseRubric({
    required this.id,
    required this.userId,
    required this.courseId,
    required this.name,
    required this.weightPercent,
    this.sortOrder = 0,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String courseId;
  final String name;
  final double weightPercent;
  final int sortOrder;
  final DateTime createdAt;

  factory CourseRubric.fromMap(Map<String, dynamic> map) {
    return CourseRubric(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      courseId: map['course_id'] as String,
      name: map['name'] as String,
      weightPercent: (map['weight_percent'] as num?)?.toDouble() ?? 0.0,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toInsertMap(String userId) {
    return {
      'user_id': userId,
      'course_id': courseId,
      'name': name.trim(),
      'weight_percent': weightPercent,
      'sort_order': sortOrder,
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'name': name.trim(),
      'weight_percent': weightPercent,
      'sort_order': sortOrder,
    };
  }

  CourseRubric copyWith({
    String? id,
    String? userId,
    String? courseId,
    String? name,
    double? weightPercent,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return CourseRubric(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      courseId: courseId ?? this.courseId,
      name: name ?? this.name,
      weightPercent: weightPercent ?? this.weightPercent,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
