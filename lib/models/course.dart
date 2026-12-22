import 'package:material_ui/material_ui.dart';
import 'package:study_habit_app/config/app_theme.dart';

/// Modelo de curso con institución opcional y escala de calificación.
class Course {
  const Course({
    required this.id,
    required this.userId,
    this.institutionId,
    required this.name,
    required this.colorHex,
    this.maxGrade = 100.0,
    this.minPassingGrade = 70.0,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String? institutionId;
  final String name;
  final String colorHex;
  final double maxGrade;
  final double minPassingGrade;
  final DateTime createdAt;

  Color get color => parseHexColor(colorHex);

  factory Course.fromMap(Map<String, dynamic> map) {
    return Course(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      institutionId: map['institution_id'] as String?,
      name: map['name'] as String,
      colorHex: (map['color_hex'] as String?) ?? '#4F46E5',
      maxGrade: (map['max_grade'] as num?)?.toDouble() ?? 100.0,
      minPassingGrade: (map['min_passing_grade'] as num?)?.toDouble() ?? 70.0,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toInsertMap(String userId) {
    return {
      'user_id': userId,
      'institution_id': institutionId,
      'name': name.trim(),
      'color_hex': colorHex,
      'max_grade': maxGrade,
      'min_passing_grade': minPassingGrade,
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'institution_id': institutionId,
      'name': name.trim(),
      'color_hex': colorHex,
      'max_grade': maxGrade,
      'min_passing_grade': minPassingGrade,
    };
  }

  Course copyWith({
    String? id,
    String? userId,
    String? institutionId,
    bool clearInstitutionId = false,
    String? name,
    String? colorHex,
    double? maxGrade,
    double? minPassingGrade,
    DateTime? createdAt,
  }) {
    return Course(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      institutionId:
          clearInstitutionId ? null : (institutionId ?? this.institutionId),
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      maxGrade: maxGrade ?? this.maxGrade,
      minPassingGrade: minPassingGrade ?? this.minPassingGrade,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
