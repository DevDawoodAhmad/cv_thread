import 'package:sqflite/sqflite.dart';

import '../../domain/models/bullet.dart';
import '../../domain/models/entry.dart';
import '../../domain/models/personal_details.dart';
import '../../domain/models/resume.dart';
import '../../domain/models/resume_editor_data.dart';
import '../../domain/models/section.dart';
import '../../domain/repositories/resume_editor_repository.dart';
import '../daos/bullet_dao.dart';
import '../daos/entry_dao.dart';
import '../daos/resume_dao.dart';
import '../daos/section_dao.dart';

class SqliteResumeEditorRepository implements ResumeEditorRepository {
  const SqliteResumeEditorRepository(this._database);

  final Database _database;

  @override
  Future<Resume> updateResume(Resume resume) async {
    final id = resume.id;
    if (id == null || await ResumeDao(_database).update(resume) == 0) {
      throw StateError('The resume could not be updated.');
    }
    final updated = await ResumeDao(_database).getById(id);
    if (updated == null) {
      throw StateError('The updated resume could not be loaded.');
    }
    return updated;
  }

  @override
  Future<ResumeEditorData> load(int resumeId) {
    return _database.transaction((transaction) async {
      final resume = await ResumeDao(transaction).getById(resumeId);
      if (resume == null) {
        throw StateError('Resume $resumeId does not exist.');
      }

      final sectionDao = SectionDao(transaction);
      await _ensureDefaultSections(sectionDao, resumeId);
      final sections = await sectionDao.getByResumeId(resumeId);
      final entryDao = EntryDao(transaction);
      final bulletDao = BulletDao(transaction);
      final editorSections = <ResumeEditorSection>[];

      for (final section in sections) {
        final sectionId = section.id;
        if (sectionId == null) {
          throw StateError('A saved section is missing its id.');
        }
        final entries = await entryDao.getBySectionId(sectionId);
        final editorEntries = <ResumeEditorEntry>[];
        for (final entry in entries) {
          final entryId = entry.id;
          if (entryId == null) {
            throw StateError('A saved entry is missing its id.');
          }
          editorEntries.add(
            ResumeEditorEntry(
              entry: entry,
              bullets: await bulletDao.getByEntryId(entryId),
            ),
          );
        }
        editorSections.add(
          ResumeEditorSection(section: section, entries: editorEntries),
        );
      }
      return ResumeEditorData(resume: resume, sections: editorSections);
    });
  }

  @override
  Future<Entry> addEntry(Entry entry) async {
    final entryDao = EntryDao(_database);
    final id = await entryDao.insert(entry);
    final created = await entryDao.getById(id);
    if (created == null) {
      throw StateError('The newly created entry could not be loaded.');
    }
    return created;
  }

  @override
  Future<Entry> updateEntry(Entry entry) async {
    final id = entry.id;
    if (id == null || await EntryDao(_database).update(entry) == 0) {
      throw StateError('The entry could not be updated.');
    }
    final updated = await EntryDao(_database).getById(id);
    if (updated == null) {
      throw StateError('The updated entry could not be loaded.');
    }
    return updated;
  }

  @override
  Future<void> deleteEntry(int entryId) async {
    await EntryDao(_database).delete(entryId);
  }

  @override
  Future<Bullet> addBullet(Bullet bullet) async {
    final bulletDao = BulletDao(_database);
    final id = await bulletDao.insert(bullet);
    final created = await bulletDao.getById(id);
    if (created == null) {
      throw StateError('The newly created bullet could not be loaded.');
    }
    return created;
  }

  @override
  Future<Bullet> updateBullet(Bullet bullet) async {
    final id = bullet.id;
    if (id == null || await BulletDao(_database).update(bullet) == 0) {
      throw StateError('The bullet could not be updated.');
    }
    final updated = await BulletDao(_database).getById(id);
    if (updated == null) {
      throw StateError('The updated bullet could not be loaded.');
    }
    return updated;
  }

  @override
  Future<void> deleteBullet(int bulletId) async {
    await BulletDao(_database).delete(bulletId);
  }

  @override
  Future<Section> addSection(int resumeId, String title) {
    final normalizedTitle = _requireSectionTitle(title);
    return _database.transaction((transaction) async {
      final resume = await ResumeDao(transaction).getById(resumeId);
      if (resume == null) {
        throw StateError('Resume $resumeId does not exist.');
      }
      final sectionDao = SectionDao(transaction);
      await _ensureDefaultSections(sectionDao, resumeId);
      final sections = await sectionDao.getByResumeId(resumeId);
      final nextOrder = sections.fold<int>(
        0,
            (maximum, section) =>
        section.sortOrder >= maximum ? section.sortOrder + 1 : maximum,
      );
      final section = Section(
        resumeId: resumeId,
        type: 'custom',
        title: normalizedTitle,
        sortOrder: nextOrder,
        isVisible: true,
      );
      final id = await sectionDao.insert(section);
      final created = await sectionDao.getById(id);
      if (created == null) {
        throw StateError('The new section could not be loaded.');
      }
      return created;
    });
  }

  @override
  Future<Section> renameSection(int sectionId, String title) {
    final normalizedTitle = _requireSectionTitle(title);
    return _database.transaction((transaction) async {
      final sectionDao = SectionDao(transaction);
      final section = await sectionDao.getById(sectionId);
      if (section == null || section.type == 'personal') {
        throw StateError('This section cannot be renamed.');
      }
      final updated = section.copyWith(title: normalizedTitle);
      if (await sectionDao.update(updated) == 0) {
        throw StateError('The section could not be renamed.');
      }
      return updated;
    });
  }

  @override
  Future<void> deleteSection(int sectionId) {
    return _database.transaction((transaction) async {
      final sectionDao = SectionDao(transaction);
      final section = await sectionDao.getById(sectionId);
      if (section == null || section.type != 'custom') {
        throw StateError('Only a saved custom section can be deleted.');
      }
      if ((await EntryDao(transaction).getBySectionId(sectionId)).isNotEmpty) {
        throw StateError('Remove the section entries before deleting it.');
      }
      await sectionDao.delete(sectionId);
      await _normalizeSectionOrder(
        sectionDao,
        await sectionDao.getByResumeId(section.resumeId),
      );
    });
  }

  @override
  Future<void> savePersonalDetails(int resumeId, PersonalDetails details) {
    return _database.transaction((transaction) async {
      final resume = await ResumeDao(transaction).getById(resumeId);
      if (resume == null) {
        throw StateError('Resume $resumeId does not exist.');
      }
      final sectionDao = SectionDao(transaction);
      await _ensureDefaultSections(sectionDao, resumeId);
      final sections = await sectionDao.getByResumeId(resumeId);
      final personal = _requiredSection(sections, 'personal');
      final personalId = personal.id;
      if (personalId == null) {
        throw StateError('The Personal section is missing its id.');
      }

      final entryDao = EntryDao(transaction);
      final existingEntries = await entryDao.getBySectionId(personalId);
      final current = existingEntries.isEmpty ? null : existingEntries.first;
      final title = details.fullName.trim();
      final subtitle = _nullable(details.headline);
      final location = _nullable(details.location);
      late final int entryId;

      if (current == null) {
        entryId = await entryDao.insert(
          Entry(
            sectionId: personalId,
            title: title,
            subtitle: subtitle,
            location: location,
            photoPath: details.photoPath,
            includePhoto: details.includePhoto,
            isCurrent: false,
            sortOrder: 0,
          ),
        );
      } else {
        final id = current.id;
        if (id == null) {
          throw StateError('The saved Personal entry is missing its id.');
        }
        entryId = id;
        await entryDao.update(
          current.copyWith(
            title: title,
            subtitle: subtitle,
            location: location,
            photoPath: details.photoPath,
            includePhoto: details.includePhoto,
          ),
        );
      }

      final bulletDao = BulletDao(transaction);
      final existingBullets = await bulletDao.getByEntryId(entryId);
      await _savePersonalBullet(
        bulletDao,
        existingBullets,
        entryId,
        'Email:',
        details.email,
      );
      await _savePersonalBullet(
        bulletDao,
        existingBullets,
        entryId,
        'Phone:',
        details.phone,
      );
      await _savePersonalBullet(
        bulletDao,
        existingBullets,
        entryId,
        'Summary:',
        details.summary,
      );
      for (final label in professionalLinkLabels) {
        await _savePersonalBullet(
          bulletDao,
          existingBullets,
          entryId,
          '$label:',
          details.professionalLinks[label] ?? '',
        );
      }
    });
  }

  @override
  Future<void> reorderSections(int resumeId, List<int> sectionIds) {
    return _database.transaction((transaction) async {
      final sectionDao = SectionDao(transaction);
      final sections = await sectionDao.getByResumeId(resumeId);
      final savedIds = sections.map((section) => section.id).toSet();
      if (sectionIds.length != sections.length ||
          sectionIds.toSet().length != sectionIds.length ||
          !sectionIds.toSet().containsAll(savedIds)) {
        throw ArgumentError.value(
          sectionIds,
          'sectionIds',
          'The order must include each saved section exactly once.',
        );
      }

      final sectionsById = {
        for (final section in sections) section.id!: section,
      };
      for (var index = 0; index < sectionIds.length; index++) {
        final section = sectionsById[sectionIds[index]]!;
        await sectionDao.update(section.copyWith(sortOrder: index));
      }
    });
  }

  Future<void> _ensureDefaultSections(
      SectionDao sectionDao,
      int resumeId,
      ) async {
    var sections = await sectionDao.getByResumeId(resumeId);
    final normalizeLegacyDefaultOrder =
        _findSection(sections, 'personal') == null &&
            _findSection(sections, 'summary') != null;
    var personal = _findSection(sections, 'personal');
    if (personal == null) {
      final legacySummary = _findSection(sections, 'summary');
      if (legacySummary != null) {
        await sectionDao.update(
          legacySummary.copyWith(type: 'personal', title: 'Personal'),
        );
      } else {
        await sectionDao.insert(
          _newSection(
            resumeId,
            'personal',
            'Personal',
            _nextSortOrder(sections),
          ),
        );
      }
    }

    for (final (type, title) in _requiredSections.skip(1)) {
      sections = await sectionDao.getByResumeId(resumeId);
      if (_findSection(sections, type) == null) {
        await sectionDao.insert(
          _newSection(resumeId, type, title, _nextSortOrder(sections)),
        );
      }
    }

    sections = await sectionDao.getByResumeId(resumeId);
    for (final (type, title) in _requiredSections) {
      final section = _findSection(sections, type);
      if (section == null) {
        throw StateError('The $title section could not be initialized.');
      }
      // Keep the name the user chose. Only fill in a missing one.
      final normalized = section.copyWith(
        type: type,
        title: section.title.trim().isEmpty ? title : section.title,
      );
      if (normalized.type != section.type ||
          normalized.title != section.title) {
        await sectionDao.update(normalized);
      }
    }
    sections = await sectionDao.getByResumeId(resumeId);
    if (normalizeLegacyDefaultOrder) {
      final requiredOrder = {
        for (var index = 0; index < _requiredSections.length; index++)
          _requiredSections[index].$1: index,
      };
      sections = sections.toList()
        ..sort((first, second) {
          final firstOrder =
              requiredOrder[first.type] ?? _requiredSections.length;
          final secondOrder =
              requiredOrder[second.type] ?? _requiredSections.length;
          if (firstOrder != secondOrder) {
            return firstOrder.compareTo(secondOrder);
          }
          final order = first.sortOrder.compareTo(second.sortOrder);
          return order != 0 ? order : (first.id ?? 0).compareTo(second.id ?? 0);
        });
    }
    await _normalizeSectionOrder(sectionDao, sections);
  }

  Future<void> _normalizeSectionOrder(
      SectionDao sectionDao,
      List<Section> orderedSections,
      ) async {
    for (var index = 0; index < orderedSections.length; index++) {
      final section = orderedSections[index];
      if (section.sortOrder != index) {
        await sectionDao.update(section.copyWith(sortOrder: index));
      }
    }
  }

  int _nextSortOrder(List<Section> sections) => sections.fold<int>(
    0,
        (maximum, section) =>
    section.sortOrder >= maximum ? section.sortOrder + 1 : maximum,
  );

  String _requireSectionTitle(String title) {
    final trimmed = title.trim();
    if (trimmed.isEmpty || trimmed.length > 60) {
      throw ArgumentError.value(
        title,
        'title',
        'Section titles must contain 1 to 60 characters.',
      );
    }
    return trimmed;
  }

  Section? _findSection(List<Section> sections, String type) {
    for (final section in sections) {
      if (section.type.toLowerCase() == type) {
        return section;
      }
    }
    return null;
  }

  Section _requiredSection(List<Section> sections, String type) {
    final section = _findSection(sections, type);
    if (section == null) {
      throw StateError('The $type section could not be found.');
    }
    return section;
  }

  Section _newSection(int resumeId, String type, String title, int sortOrder) {
    return Section(
      resumeId: resumeId,
      type: type,
      title: title,
      sortOrder: sortOrder,
      isVisible: true,
    );
  }

  Future<void> _savePersonalBullet(
      BulletDao bulletDao,
      List<Bullet> existingBullets,
      int entryId,
      String label,
      String value,
      ) async {
    final matching = existingBullets
        .where((bullet) => bullet.content.startsWith(label))
        .toList();
    final trimmedValue = value.trim();
    if (trimmedValue.isEmpty) {
      for (final bullet in matching) {
        if (bullet.id != null) {
          await bulletDao.delete(bullet.id!);
        }
      }
      return;
    }

    final content = '$label $trimmedValue';
    final first = matching.isEmpty ? null : matching.first;
    if (first == null) {
      final currentBullets = await bulletDao.getByEntryId(entryId);
      final sortOrder = currentBullets.fold<int>(
        0,
            (maximum, bullet) =>
        bullet.sortOrder >= maximum ? bullet.sortOrder + 1 : maximum,
      );
      await bulletDao.insert(
        Bullet(entryId: entryId, content: content, sortOrder: sortOrder),
      );
      return;
    }
    await bulletDao.update(first.copyWith(content: content));
  }

  String? _nullable(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

const List<(String, String)> _requiredSections = [
  ('personal', 'Personal'),
  ('education', 'Education'),
  ('experience', 'Experience'),
  ('skills', 'Skills'),
  ('extras', 'Extras'),
];