import 'model_map_values.dart';

class BulletLibraryItem {
  const BulletLibraryItem({
    this.id,
    required this.roleCategory,
    required this.skillTag,
    required this.content,
    required this.isActionVerbStrong,
  });

  final int? id;
  final String roleCategory;
  final String skillTag;
  final String content;
  final bool isActionVerbStrong;

  factory BulletLibraryItem.fromMap(Map<String, Object?> map) {
    return BulletLibraryItem(
      id: nullableInt(map['id']),
      roleCategory: requiredString(map, 'role_category'),
      skillTag: requiredString(map, 'skill_tag'),
      content: requiredString(map, 'content'),
      isActionVerbStrong: boolFromMap(map['is_action_verb_strong']),
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'role_category': roleCategory,
    'skill_tag': skillTag,
    'content': content,
    'is_action_verb_strong': isActionVerbStrong ? 1 : 0,
  };

  BulletLibraryItem copyWith({
    int? id,
    String? roleCategory,
    String? skillTag,
    String? content,
    bool? isActionVerbStrong,
  }) {
    return BulletLibraryItem(
      id: id ?? this.id,
      roleCategory: roleCategory ?? this.roleCategory,
      skillTag: skillTag ?? this.skillTag,
      content: content ?? this.content,
      isActionVerbStrong: isActionVerbStrong ?? this.isActionVerbStrong,
    );
  }
}
