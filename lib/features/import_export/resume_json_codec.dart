import 'dart:convert';

import 'package:path/path.dart' as path;

import '../../core/theme/cv_typography.dart';
import '../../domain/models/bullet.dart';
import '../../domain/models/entry.dart';
import '../../domain/models/resume.dart';
import '../../domain/models/resume_layout.dart';
import '../../domain/models/resume_editor_data.dart';
import '../../domain/models/section.dart';
import '../editor/services/local_photo_store.dart';

class ResumeJsonCodec {
  const ResumeJsonCodec();

  static const format = 'skill-studio-resume';
  static const version = 1;
  static const maxInputCharacters = 20 * 1024 * 1024;
  static const _maxSections = 100;
  static const _maxEntries = 1000;
  static const _maxBullets = 5000;
  static const _maxPhotoBytes = 10 * 1024 * 1024;

  Future<String> encode(ResumeEditorData data) async {
    final sections = <Map<String, Object?>>[];
    for (final section in data.sections) {
      final entries = <Map<String, Object?>>[];
      for (final item in section.entries) {
        final entry = item.entry;
        final entryMap = <String, Object?>{
          'title': entry.title,
          'subtitle': entry.subtitle,
          'location': entry.location,
          'start_date': entry.startDate,
          'end_date': entry.endDate,
          'is_current': entry.isCurrent,
          'sort_order': entry.sortOrder,
          'include_photo': entry.includePhoto,
          'bullets': [
            for (final bullet in item.bullets)
              {'content': bullet.content, 'sort_order': bullet.sortOrder},
          ],
        };
        final photoPath = entry.photoPath?.trim();
        if (photoPath != null && photoPath.isNotEmpty) {
          final bytes = await LocalPhotoStore.read(photoPath);
          if (bytes == null || bytes.isEmpty || bytes.length > _maxPhotoBytes) {
            throw const FormatException(
              'A profile photo could not be included in this backup. '
                  'Remove or reselect the photo, then try again.',
            );
          }
          final extension = path.extension(photoPath).toLowerCase();
          if (!const ['.jpg', '.jpeg', '.png'].contains(extension)) {
            throw const FormatException(
              'Only JPG and PNG profile photos can be backed up.',
            );
          }
          entryMap
            ..['photo_extension'] = extension
            ..['photo_base64'] = base64Encode(bytes);
        }
        entries.add(entryMap);
      }
      sections.add({
        'type': section.section.type,
        'title': section.section.title,
        'sort_order': section.section.sortOrder,
        'is_visible': section.section.isVisible,
        'entries': entries,
      });
    }

    return const JsonEncoder.withIndent('  ').convert({
      'format': format,
      'version': version,
      'resume': {
        'title': data.resume.title,
        'template_id': data.resume.templateId,
        'accent_color': data.resume.accentColor,
        'heading_font': data.resume.headingFont,
        'body_font': data.resume.bodyFont,
        'updated_at': data.resume.updatedAt,
        'created_at': data.resume.createdAt,
        'layout_settings': data.resume.layout.encode(),
      },
      'sections': sections,
    });
  }

  Future<ResumeEditorData> decode(String source) async {
    final input = source.trim();
    if (input.isEmpty) {
      throw const FormatException('Paste resume JSON or plain text to import.');
    }
    if (input.length > maxInputCharacters) {
      throw const FormatException('Resume input is too large to import.');
    }
    if (input.startsWith('{') || input.startsWith('[')) {
      return _decodeJson(input);
    }
    return _decodePlainText(input);
  }

  Future<ResumeEditorData> _decodeJson(String source) async {
    late final Map<String, Object?> root;
    try {
      root = _object(jsonDecode(source), 'root');
    } on FormatException catch (error) {
      throw FormatException('Invalid resume JSON: ${error.message}');
    }
    if (root['format'] != format) {
      throw const FormatException(
        'This JSON is not a Skill Studio resume backup.',
      );
    }
    if (root['version'] != version) {
      throw FormatException(
        'Unsupported resume backup version: ${root['version']}.',
      );
    }
    final resumeMap = _object(root['resume'], 'resume');
    final title = _string(resumeMap, 'title', 'resume').trim();
    if (title.isEmpty || title.length > 120) {
      throw const FormatException(
        'Resume title must contain 1 to 120 characters.',
      );
    }
    final now = DateTime.now().toUtc().toIso8601String();
    final resume = Resume(
      title: title,
      templateId: _optionalString(resumeMap, 'template_id') ?? 'modern',
      accentColor: _optionalString(resumeMap, 'accent_color') ?? '#0E9488',
      headingFont:
      _optionalString(resumeMap, 'heading_font') ??
          CvTypography.defaultHeadingFamily,
      bodyFont:
      _optionalString(resumeMap, 'body_font') ??
          CvTypography.defaultBodyFamily,
      updatedAt: _optionalString(resumeMap, 'updated_at') ?? now,
      createdAt: _optionalString(resumeMap, 'created_at') ?? now,
      layout: ResumeLayout.decode(
        _optionalString(resumeMap, 'layout_settings'),
      ),
    );
    final sectionMaps = _list(root['sections'], 'sections');
    if (sectionMaps.length > _maxSections) {
      throw const FormatException('A resume can contain at most 100 sections.');
    }

    var entryCount = 0;
    var bulletCount = 0;
    final sections = <ResumeEditorSection>[];
    for (
    var sectionIndex = 0;
    sectionIndex < sectionMaps.length;
    sectionIndex++
    ) {
      final sectionMap = _object(
        sectionMaps[sectionIndex],
        'sections[$sectionIndex]',
      );
      final type = _string(
        sectionMap,
        'type',
        'sections[$sectionIndex]',
      ).trim();
      final sectionTitle = _string(
        sectionMap,
        'title',
        'sections[$sectionIndex]',
      ).trim();
      if (type.isEmpty || sectionTitle.isEmpty || sectionTitle.length > 60) {
        throw FormatException(
          'Section ${sectionIndex + 1} has invalid details.',
        );
      }
      final sortOrder = _nonNegativeInt(
        sectionMap['sort_order'],
        'sections[$sectionIndex].sort_order',
        fallback: sectionIndex,
      );
      final visible = _boolean(
        sectionMap['is_visible'],
        'sections[$sectionIndex].is_visible',
        fallback: true,
      );
      final entryMaps = _list(
        sectionMap['entries'] ?? const [],
        'sections[$sectionIndex].entries',
      );
      entryCount += entryMaps.length;
      if (entryCount > _maxEntries) {
        throw const FormatException(
          'A resume can contain at most 1000 entries.',
        );
      }
      final entries = <ResumeEditorEntry>[];
      for (var entryIndex = 0; entryIndex < entryMaps.length; entryIndex++) {
        final entryMap = _object(
          entryMaps[entryIndex],
          'sections[$sectionIndex].entries[$entryIndex]',
        );
        final location = 'sections[$sectionIndex].entries[$entryIndex]';
        final bulletsRaw = _list(
          entryMap['bullets'] ?? const [],
          '$location.bullets',
        );
        bulletCount += bulletsRaw.length;
        if (bulletCount > _maxBullets) {
          throw const FormatException(
            'A resume can contain at most 5000 bullets.',
          );
        }
        final bullets = <Bullet>[];
        for (
        var bulletIndex = 0;
        bulletIndex < bulletsRaw.length;
        bulletIndex++
        ) {
          final bulletMap = _object(
            bulletsRaw[bulletIndex],
            '$location.bullets[$bulletIndex]',
          );
          bullets.add(
            Bullet(
              entryId: 0,
              content: _string(
                bulletMap,
                'content',
                '$location.bullets[$bulletIndex]',
              ),
              sortOrder: _nonNegativeInt(
                bulletMap['sort_order'],
                '$location.bullets[$bulletIndex].sort_order',
                fallback: bulletIndex,
              ),
            ),
          );
        }
        final photoBase64 = entryMap['photo_base64'];
        final photoExtension = entryMap['photo_extension'];
        String? photoPath;
        if (photoBase64 != null) {
          if (photoBase64 is! String || photoExtension is! String) {
            throw FormatException('$location contains an invalid photo.');
          }
          final extension = photoExtension.toLowerCase();
          if (!const ['.jpg', '.jpeg', '.png'].contains(extension)) {
            throw FormatException(
              '$location contains an unsupported photo type.',
            );
          }
          if (photoBase64.length > 14 * 1024 * 1024) {
            throw FormatException('$location photo exceeds the 10 MB limit.');
          }
          late final List<int> bytes;
          try {
            bytes = base64Decode(photoBase64);
          } on FormatException {
            throw FormatException('$location contains invalid photo data.');
          }
          if (bytes.isEmpty || bytes.length > _maxPhotoBytes) {
            throw FormatException('$location photo exceeds the 10 MB limit.');
          }
          try {
            photoPath = await LocalPhotoStore.saveBytes(bytes, extension);
          } on UnsupportedError {
            throw const FormatException(
              'This platform cannot restore profile photos from JSON.',
            );
          }
        }
        entries.add(
          ResumeEditorEntry(
            entry: Entry(
              sectionId: 0,
              title: _string(entryMap, 'title', location),
              subtitle: _nullableString(entryMap, 'subtitle', location),
              location: _nullableString(entryMap, 'location', location),
              startDate: _nullableString(entryMap, 'start_date', location),
              endDate: _nullableString(entryMap, 'end_date', location),
              isCurrent: _boolean(
                entryMap['is_current'],
                '$location.is_current',
                fallback: false,
              ),
              sortOrder: _nonNegativeInt(
                entryMap['sort_order'],
                '$location.sort_order',
                fallback: entryIndex,
              ),
              photoPath: photoPath,
              includePhoto:
              photoPath != null &&
                  _boolean(
                    entryMap['include_photo'],
                    '$location.include_photo',
                    fallback: true,
                  ),
            ),
            bullets: bullets,
          ),
        );
      }
      sections.add(
        ResumeEditorSection(
          section: Section(
            resumeId: 0,
            type: type,
            title: sectionTitle,
            sortOrder: sortOrder,
            isVisible: visible,
          ),
          entries: entries,
        ),
      );
    }
    if (sections.isEmpty) {
      throw const FormatException('The resume backup contains no sections.');
    }
    return ResumeEditorData(resume: resume, sections: sections);
  }

  ResumeEditorData _decodePlainText(String source) {
    if (source.length > 1024 * 1024) {
      throw const FormatException('Plain-text resume input exceeds 1 MB.');
    }
    final lines = source
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
    if (lines.isEmpty) {
      throw const FormatException('Paste some resume text to import.');
    }

    final sections = <_PlainSection>[
      _PlainSection('personal', 'Personal'),
      _PlainSection('education', 'Education'),
      _PlainSection('experience', 'Experience'),
      _PlainSection('skills', 'Skills'),
      _PlainSection('extras', 'Extras'),
    ];
    final customSections = <String, _PlainSection>{};
    var currentSection = 'personal';
    String? name;
    String? headline;
    String? email;
    String? phone;
    String? location;
    final summaryLines = <String>[];

    for (var lineIndex = 0; lineIndex < lines.length; lineIndex++) {
      final line = lines[lineIndex];
      final contact = _contactField(line);
      if (contact != null) {
        switch (contact.$1) {
          case 'name':
            name = contact.$2;
          case 'headline':
            headline = contact.$2;
          case 'email':
            email = contact.$2;
          case 'phone':
            phone = contact.$2;
          case 'location':
            location = contact.$2;
          case 'summary':
            summaryLines.add(contact.$2);
            currentSection = 'personal';
        }
        continue;
      }
      final heading = _heading(line);
      if (heading != null) {
        if (heading.$1 == 'custom') {
          final key = heading.$2.toLowerCase();
          customSections.putIfAbsent(
            key,
                () => _PlainSection('custom', heading.$2),
          );
          currentSection = 'custom:$key';
        } else {
          currentSection = heading.$1;
        }
        if (heading.$1 == 'personal') {
          continue;
        }
        continue;
      }
      if (currentSection == 'summary') {
        summaryLines.add(line.replaceFirst(RegExp(r'^[•*\-]\s*'), ''));
        continue;
      }
      if (currentSection == 'personal') {
        if (name == null) {
          name = line;
        } else {
          summaryLines.add(line);
        }
        continue;
      }
      final section = currentSection.startsWith('custom:')
          ? customSections[currentSection.substring('custom:'.length)]!
          : sections.firstWhere((item) => item.type == currentSection);
      if (section.type == 'skills') {
        final skills = line
            .replaceFirst(RegExp(r'^[•*\-]\s*'), '')
            .split(RegExp(r'[,;]'))
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty);
        for (final skill in skills) {
          section.entries.add(_PlainEntry(skill));
        }
        continue;
      }
      final bullet = RegExp(r'^[•*\-]\s*(.+)$').firstMatch(line);
      if (bullet != null) {
        if (section.entries.isEmpty) {
          section.entries.add(_PlainEntry(''));
        }
        section.entries.last.bullets.add(bullet.group(1)!.trim());
      } else {
        final details = line.split('|');
        section.entries.add(
          _PlainEntry(
            details.first.trim(),
            subtitle: details.length > 1
                ? details.skip(1).join('|').trim()
                : null,
          ),
        );
      }
    }

    if (name == null &&
        summaryLines.isEmpty &&
        sections.every((section) => section.entries.isEmpty) &&
        customSections.values.every((section) => section.entries.isEmpty)) {
      throw const FormatException(
        'No name or resume content was found in the pasted text.',
      );
    }
    final personal = sections.first;
    personal.entries.add(
      _PlainEntry(
        name ?? 'Imported resume',
        subtitle: headline,
        location: location,
        bullets: [
          if (email?.isNotEmpty == true) 'Email: $email',
          if (phone?.isNotEmpty == true) 'Phone: $phone',
          if (summaryLines.isNotEmpty) 'Summary: ${summaryLines.join(' ')}',
        ],
      ),
    );
    final now = DateTime.now().toUtc().toIso8601String();
    final resumeTitle = name?.trim().isNotEmpty == true
        ? name!.trim()
        : 'Imported resume';
    final allSections = [...sections, ...customSections.values];
    return ResumeEditorData(
      resume: Resume(
        title: resumeTitle,
        templateId: 'modern',
        accentColor: '#0E9488',
        headingFont: CvTypography.defaultHeadingFamily,
        bodyFont: CvTypography.defaultBodyFamily,
        updatedAt: now,
        createdAt: now,
      ),
      sections: [
        for (var index = 0; index < allSections.length; index++)
          ResumeEditorSection(
            section: Section(
              resumeId: 0,
              type: allSections[index].type,
              title: allSections[index].title,
              sortOrder: index,
              isVisible: true,
            ),
            entries: [
              for (
              var entryIndex = 0;
              entryIndex < allSections[index].entries.length;
              entryIndex++
              )
                ResumeEditorEntry(
                  entry: Entry(
                    sectionId: 0,
                    title: allSections[index].entries[entryIndex].title,
                    subtitle: allSections[index].entries[entryIndex].subtitle,
                    location: allSections[index].entries[entryIndex].location,
                    isCurrent: false,
                    sortOrder: entryIndex,
                  ),
                  bullets: [
                    for (
                    var bulletIndex = 0;
                    bulletIndex <
                        allSections[index].entries[entryIndex].bullets.length;
                    bulletIndex++
                    )
                      Bullet(
                        entryId: 0,
                        content: allSections[index]
                            .entries[entryIndex]
                            .bullets[bulletIndex],
                        sortOrder: bulletIndex,
                      ),
                  ],
                ),
            ],
          ),
      ],
    );
  }

  (String, String)? _contactField(String line) {
    final separator = line.indexOf(':');
    if (separator <= 0) {
      return null;
    }
    final key = line.substring(0, separator).trim().toLowerCase();
    final value = line.substring(separator + 1).trim();
    if (value.isEmpty) {
      return null;
    }
    return switch (key) {
      'name' || 'full name' => ('name', value),
      'headline' || 'role' || 'title' => ('headline', value),
      'email' => ('email', value),
      'phone' || 'telephone' => ('phone', value),
      'location' || 'address' => ('location', value),
      'summary' || 'objective' => ('summary', value),
      _ => null,
    };
  }

  (String, String)? _heading(String line) {
    final key = line.toLowerCase().replaceAll(RegExp(r'[:\s]+$'), '').trim();
    return switch (key) {
      'personal' || 'contact' => ('personal', 'Personal'),
      'summary' ||
      'professional summary' ||
      'objective' => ('summary', 'Summary'),
      'education' || 'academic background' => ('education', 'Education'),
      'experience' ||
      'work experience' ||
      'employment history' => ('experience', 'Experience'),
      'skills' || 'technical skills' => ('skills', 'Skills'),
      'extras' || 'additional information' => ('extras', 'Extras'),
      'projects' ||
      'certifications' ||
      'languages' ||
      'publications' ||
      'patents' ||
      'volunteering' ||
      'awards' => ('custom', _titleCase(key)),
      _ => null,
    };
  }

  Map<String, Object?> _object(Object? value, String location) {
    if (value is! Map) {
      throw FormatException('$location must be a JSON object.');
    }
    final result = <String, Object?>{};
    for (final entry in value.entries) {
      if (entry.key is! String) {
        throw FormatException('$location contains a non-string key.');
      }
      result[entry.key as String] = entry.value;
    }
    return result;
  }

  List<Object?> _list(Object? value, String location) {
    if (value is! List) {
      throw FormatException('$location must be a JSON array.');
    }
    return List<Object?>.of(value);
  }

  String _string(Map<String, Object?> map, String key, String location) {
    final value = map[key];
    if (value is! String) {
      throw FormatException('$location.$key must be text.');
    }
    return value;
  }

  String? _optionalString(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value == null) {
      return null;
    }
    if (value is! String) {
      throw FormatException('resume.$key must be text.');
    }
    return value;
  }

  String? _nullableString(
      Map<String, Object?> map,
      String key,
      String location,
      ) {
    final value = map[key];
    if (value == null) {
      return null;
    }
    if (value is! String) {
      throw FormatException('$location.$key must be text or null.');
    }
    return value;
  }

  int _nonNegativeInt(Object? value, String location, {required int fallback}) {
    if (value == null) {
      return fallback;
    }
    if (value is! int || value < 0) {
      throw FormatException('$location must be a non-negative integer.');
    }
    return value;
  }

  bool _boolean(Object? value, String location, {required bool fallback}) {
    if (value == null) {
      return fallback;
    }
    if (value is! bool) {
      throw FormatException('$location must be true or false.');
    }
    return value;
  }

  String _titleCase(String value) => value
      .split(RegExp(r'\s+'))
      .map(
        (word) => word.isEmpty
        ? word
        : '${word[0].toUpperCase()}${word.substring(1)}',
  )
      .join(' ');
}

class _PlainSection {
  _PlainSection(this.type, this.title);

  final String type;
  final String title;
  final List<_PlainEntry> entries = [];
}

class _PlainEntry {
  _PlainEntry(this.title, {this.subtitle, this.location, List<String>? bullets})
      : bullets = bullets ?? [];

  final String title;
  final String? subtitle;
  final String? location;
  final List<String> bullets;
}
