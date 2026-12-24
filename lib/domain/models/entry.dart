import 'model_map_values.dart';

class Entry {
  const Entry({
    this.id,
    required this.sectionId,
    required this.title,
    this.subtitle,
    this.location,
    this.startDate,
    this.endDate,
    required this.isCurrent,
    required this.sortOrder,
    this.photoPath,
    this.includePhoto = false,
  });

  static const Object _unset = Object();

  final int? id;
  final int sectionId;
  final String title;
  final String? subtitle;
  final String? location;
  final String? startDate;
  final String? endDate;
  final bool isCurrent;
  final int sortOrder;
  final String? photoPath;
  final bool includePhoto;

  factory Entry.fromMap(Map<String, Object?> map) {
    return Entry(
      id: nullableInt(map['id']),
      sectionId: requiredInt(map, 'section_id'),
      title: requiredString(map, 'title'),
      subtitle: nullableString(map['subtitle']),
      location: nullableString(map['location']),
      startDate: nullableString(map['start_date']),
      endDate: nullableString(map['end_date']),
      isCurrent: boolFromMap(map['is_current']),
      sortOrder: requiredInt(map, 'sort_order'),
      photoPath: nullableString(map['photo_path']),
      includePhoto: map['include_photo'] == null
          ? false
          : boolFromMap(map['include_photo']),
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'section_id': sectionId,
    'title': title,
    'subtitle': subtitle,
    'location': location,
    'start_date': startDate,
    'end_date': endDate,
    'is_current': isCurrent ? 1 : 0,
    'sort_order': sortOrder,
    'photo_path': photoPath,
    'include_photo': includePhoto ? 1 : 0,
  };

  Entry copyWith({
    int? id,
    int? sectionId,
    String? title,
    Object? subtitle = _unset,
    Object? location = _unset,
    Object? startDate = _unset,
    Object? endDate = _unset,
    bool? isCurrent,
    int? sortOrder,
    Object? photoPath = _unset,
    bool? includePhoto,
  }) {
    return Entry(
      id: id ?? this.id,
      sectionId: sectionId ?? this.sectionId,
      title: title ?? this.title,
      subtitle: identical(subtitle, _unset)
          ? this.subtitle
          : subtitle as String?,
      location: identical(location, _unset)
          ? this.location
          : location as String?,
      startDate: identical(startDate, _unset)
          ? this.startDate
          : startDate as String?,
      endDate: identical(endDate, _unset) ? this.endDate : endDate as String?,
      isCurrent: isCurrent ?? this.isCurrent,
      sortOrder: sortOrder ?? this.sortOrder,
      photoPath: identical(photoPath, _unset)
          ? this.photoPath
          : photoPath as String?,
      includePhoto: includePhoto ?? this.includePhoto,
    );
  }
}
