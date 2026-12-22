import 'package:material_ui/material_ui.dart';
import 'package:study_habit_app/config/app_theme.dart';

/// Modelo de hábito diario con meta contable y unidad.
class Habit {
  const Habit({
    required this.id,
    required this.userId,
    required this.name,
    required this.colorHex,
    required this.targetCount,
    required this.unit,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String name;
  final String colorHex;
  final int targetCount;
  final String unit;
  final DateTime createdAt;

  Color get color => parseHexColor(colorHex, fallback: const Color(0xFF10B981));

  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      name: map['name'] as String,
      colorHex: (map['color_hex'] as String?) ?? '#10B981',
      targetCount: (map['target_count'] as int?) ?? 1,
      unit: (map['unit'] as String?) ?? 'veces',
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toInsertMap(String userId) {
    return {
      'user_id': userId,
      'name': name.trim(),
      'color_hex': colorHex,
      'target_count': targetCount,
      'unit': unit.trim().isEmpty ? 'veces' : unit.trim(),
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'name': name.trim(),
      'color_hex': colorHex,
      'target_count': targetCount,
      'unit': unit.trim().isEmpty ? 'veces' : unit.trim(),
    };
  }

  Habit copyWith({
    String? id,
    String? userId,
    String? name,
    String? colorHex,
    int? targetCount,
    String? unit,
    DateTime? createdAt,
  }) {
    return Habit(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      targetCount: targetCount ?? this.targetCount,
      unit: unit ?? this.unit,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
