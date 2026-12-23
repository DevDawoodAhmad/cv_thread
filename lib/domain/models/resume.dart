import 'model_map_values.dart';

class Resume {
  const Resume({
    this.id,
    required this.title,
    required this.templateId,
    required this.accentColor,
    required this.headingFont,
    required this.bodyFont,
    required this.updatedAt,
    required this.createdAt,
  });

  final int? id;
  final String title;
  final String templateId;
  final String accentColor;
  final String headingFont;
  final String bodyFont;
  final String updatedAt;
  final String createdAt;

  factory Resume.fromMap(Map<String, Object?> map) {
    return Resume(
      id: nullableInt(map['id']),
      title: requiredString(map, 'title'),
      templateId: requiredString(map, 'template_id'),
      accentColor: requiredString(map, 'accent_color'),
      headingFont: requiredString(map, 'heading_font'),
      bodyFont: requiredString(map, 'body_font'),
      updatedAt: requiredString(map, 'updated_at'),
      createdAt: requiredString(map, 'created_at'),
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'template_id': templateId,
    'accent_color': accentColor,
    'heading_font': headingFont,
    'body_font': bodyFont,
    'updated_at': updatedAt,
    'created_at': createdAt,
  };

  Resume copyWith({
    int? id,
    String? title,
    String? templateId,
    String? accentColor,
    String? headingFont,
    String? bodyFont,
    String? updatedAt,
    String? createdAt,
  }) {
    return Resume(
      id: id ?? this.id,
      title: title ?? this.title,
      templateId: templateId ?? this.templateId,
      accentColor: accentColor ?? this.accentColor,
      headingFont: headingFont ?? this.headingFont,
      bodyFont: bodyFont ?? this.bodyFont,
      updatedAt: updatedAt ?? this.updatedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
