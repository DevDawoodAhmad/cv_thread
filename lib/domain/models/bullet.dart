import 'model_map_values.dart';

class Bullet {
  const Bullet({
    this.id,
    required this.entryId,
    required this.content,
    required this.sortOrder,
  });

  final int? id;
  final int entryId;
  final String content;
  final int sortOrder;

  factory Bullet.fromMap(Map<String, Object?> map) {
    return Bullet(
      id: nullableInt(map['id']),
      entryId: requiredInt(map, 'entry_id'),
      content: requiredString(map, 'content'),
      sortOrder: requiredInt(map, 'sort_order'),
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'entry_id': entryId,
    'content': content,
    'sort_order': sortOrder,
  };

  Bullet copyWith({int? id, int? entryId, String? content, int? sortOrder}) {
    return Bullet(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      content: content ?? this.content,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
