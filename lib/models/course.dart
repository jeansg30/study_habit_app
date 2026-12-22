import 'package:material_ui/material_ui.dart';
import 'package:study_habit_app/config/app_theme.dart';

/// Modelo de curso (únicamente nombre y color).
class Course {
  const Course({
    required this.id,
    required this.userId,
    required this.name,
    required this.colorHex,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String name;
  final String colorHex;
  final DateTime createdAt;

  Color get color => parseHexColor(colorHex);

  factory Course.fromMap(Map<String, dynamic> map) {
    return Course(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      name: map['name'] as String,
      colorHex: (map['color_hex'] as String?) ?? '#4F46E5',
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toInsertMap(String userId) {
    return {
      'user_id': userId,
      'name': name.trim(),
      'color_hex': colorHex,
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'name': name.trim(),
      'color_hex': colorHex,
    };
  }

  Course copyWith({
    String? id,
    String? userId,
    String? name,
    String? colorHex,
    DateTime? createdAt,
  }) {
    return Course(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
