import 'model_map_values.dart';

class Section {
  const Section({
    this.id,
    required this.resumeId,
    required this.type,
    required this.title,
    required this.sortOrder,
    required this.isVisible,
  });

  final int? id;
  final int resumeId;
  final String type;
  final String title;
  final int sortOrder;
  final bool isVisible;

  factory Section.fromMap(Map<String, Object?> map) {
    return Section(
      id: nullableInt(map['id']),
      resumeId: requiredInt(map, 'resume_id'),
      type: requiredString(map, 'type'),
      title: requiredString(map, 'title'),
      sortOrder: requiredInt(map, 'sort_order'),
      isVisible: boolFromMap(map['is_visible']),
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'resume_id': resumeId,
    'type': type,
    'title': title,
    'sort_order': sortOrder,
    'is_visible': isVisible ? 1 : 0,
  };

  Section copyWith({
    int? id,
    int? resumeId,
    String? type,
    String? title,
    int? sortOrder,
    bool? isVisible,
  }) {
    return Section(
      id: id ?? this.id,
      resumeId: resumeId ?? this.resumeId,
      type: type ?? this.type,
      title: title ?? this.title,
      sortOrder: sortOrder ?? this.sortOrder,
      isVisible: isVisible ?? this.isVisible,
    );
  }
}
