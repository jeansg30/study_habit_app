import 'package:material_ui/material_ui.dart';
import 'package:study_habit_app/config/app_theme.dart';

/// Modelo de institución educativa que agrupa cursos y define escala por defecto.
class Institution {
  const Institution({
    required this.id,
    required this.userId,
    required this.name,
    required this.shortName,
    required this.termLabel,
    required this.colorHex,
    required this.maxGrade,
    required this.minPassingGrade,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String name;
  final String shortName;
  final String termLabel;
  final String colorHex;
  final double maxGrade;
  final double minPassingGrade;
  final DateTime createdAt;

  Color get color => parseHexColor(colorHex);

  String get displayTag {
    final base = shortName.trim().isNotEmpty ? shortName.trim() : name.trim();
    final term = termLabel.trim();
    return term.isNotEmpty ? '$base • $term' : base;
  }

  factory Institution.fromMap(Map<String, dynamic> map) {
    return Institution(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      name: map['name'] as String,
      shortName: (map['short_name'] as String?) ?? '',
      termLabel: (map['term_label'] as String?) ?? '',
      colorHex: (map['color_hex'] as String?) ?? '#4F46E5',
      maxGrade: (map['max_grade'] as num?)?.toDouble() ?? 100.0,
      minPassingGrade: (map['min_passing_grade'] as num?)?.toDouble() ?? 70.0,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toInsertMap(String userId) {
    return {
      'user_id': userId,
      'name': name.trim(),
      'short_name': shortName.trim(),
      'term_label': termLabel.trim(),
      'color_hex': colorHex,
      'max_grade': maxGrade,
      'min_passing_grade': minPassingGrade,
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'name': name.trim(),
      'short_name': shortName.trim(),
      'term_label': termLabel.trim(),
      'color_hex': colorHex,
      'max_grade': maxGrade,
      'min_passing_grade': minPassingGrade,
    };
  }

  Institution copyWith({
    String? id,
    String? userId,
    String? name,
    String? shortName,
    String? termLabel,
    String? colorHex,
    double? maxGrade,
    double? minPassingGrade,
    DateTime? createdAt,
  }) {
    return Institution(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      termLabel: termLabel ?? this.termLabel,
      colorHex: colorHex ?? this.colorHex,
      maxGrade: maxGrade ?? this.maxGrade,
      minPassingGrade: minPassingGrade ?? this.minPassingGrade,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
