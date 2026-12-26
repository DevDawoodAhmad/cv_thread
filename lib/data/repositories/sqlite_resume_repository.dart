import 'package:sqflite/sqflite.dart';

import '../../domain/models/bullet.dart';
import '../../domain/models/entry.dart';
import '../../domain/models/resume.dart';
import '../../domain/models/resume_editor_data.dart';
import '../../domain/models/section.dart';
import '../../domain/repositories/resume_import_repository.dart';
import '../../domain/repositories/resume_repository.dart';
import '../daos/bullet_dao.dart';
import '../daos/entry_dao.dart';
import '../daos/resume_dao.dart';
import '../daos/section_dao.dart';

class SqliteResumeRepository
    implements ResumeRepository, ResumeImportRepository {
  SqliteResumeRepository(Database database)
      : _database = database,
        _resumeDao = ResumeDao(database);

  final Database _database;
  final ResumeDao _resumeDao;

  @override
  Future<int> insert(Resume resume) => _resumeDao.insert(resume);

  @override
  Future<Resume> createWithDefaultSections(Resume resume) {
    return _database.transaction((transaction) async {
      final resumeDao = ResumeDao(transaction);
      final sectionDao = SectionDao(transaction);
      final resumeId = await resumeDao.insert(resume);

      for (var index = 0; index < _defaultSections.length; index++) {
        final (type, title) = _defaultSections[index];
        await sectionDao.insert(
          Section(
            resumeId: resumeId,
            type: type,
            title: title,
            sortOrder: index,
            isVisible: true,
          ),
        );
      }

      final created = await resumeDao.getById(resumeId);
      if (created == null) {
        throw StateError('The newly created resume could not be loaded.');
      }
      return created;
    });
  }

  @override
  Future<Resume> createFromImport(ResumeEditorData data) {
    final title = data.resume.title.trim();
    if (title.isEmpty) {
      throw const FormatException('Imported resume title must not be empty.');
    }
    if (data.sections.isEmpty) {
      throw const FormatException('Imported resume must contain sections.');
    }
    return _database.transaction((transaction) async {
      final resumeDao = ResumeDao(transaction);
      final sectionDao = SectionDao(transaction);
      final entryDao = EntryDao(transaction);
      final bulletDao = BulletDao(transaction);
      final timestamp = DateTime.now().toUtc().toIso8601String();
      final resumeId = await resumeDao.insert(
        data.resume.copyWith(
          id: null,
          title: title,
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
      );
      final orderedSections = data.sections.asMap().entries.toList()
        ..sort((first, second) {
          final order = first.value.section.sortOrder.compareTo(
            second.value.section.sortOrder,
          );
          return order != 0 ? order : first.key.compareTo(second.key);
        });
      for (
      var sectionIndex = 0;
      sectionIndex < orderedSections.length;
      sectionIndex++
      ) {
        final importedSection = orderedSections[sectionIndex].value;
        final sectionId = await sectionDao.insert(
          Section(
            resumeId: resumeId,
            type: importedSection.section.type,
            title: importedSection.section.title,
            sortOrder: sectionIndex,
            isVisible: importedSection.section.isVisible,
          ),
        );
        final orderedEntries = importedSection.entries.asMap().entries.toList()
          ..sort((first, second) {
            final order = first.value.entry.sortOrder.compareTo(
              second.value.entry.sortOrder,
            );
            return order != 0 ? order : first.key.compareTo(second.key);
          });
        for (
        var entryIndex = 0;
        entryIndex < orderedEntries.length;
        entryIndex++
        ) {
          final importedEntry = orderedEntries[entryIndex].value;
          final entryId = await entryDao.insert(
            importedEntry.entry.copyWith(
              id: null,
              sectionId: sectionId,
              sortOrder: entryIndex,
            ),
          );
          final orderedBullets = importedEntry.bullets.asMap().entries.toList()
            ..sort((first, second) {
              final order = first.value.sortOrder.compareTo(
                second.value.sortOrder,
              );
              return order != 0 ? order : first.key.compareTo(second.key);
            });
          for (
          var bulletIndex = 0;
          bulletIndex < orderedBullets.length;
          bulletIndex++
          ) {
            await bulletDao.insert(
              orderedBullets[bulletIndex].value.copyWith(
                id: null,
                entryId: entryId,
                sortOrder: bulletIndex,
              ),
            );
          }
        }
      }
      final created = await resumeDao.getById(resumeId);
      if (created == null) {
        throw StateError('The imported resume could not be loaded.');
      }
      return created;
    });
  }

  @override
  Future<Resume?> getById(int id) => _resumeDao.getById(id);

  @override
  Future<List<Resume>> getAll() => _resumeDao.getAll();

  @override
  Future<int> update(Resume resume) => _resumeDao.update(resume);

  @override
  Future<int> delete(int id) => _resumeDao.delete(id);

  @override
  Future<Resume> duplicate(
      int id, {
        required String title,
        required String timestamp,
      }) {
    return _database.transaction((transaction) async {
      final resumeDao = ResumeDao(transaction);
      final sectionDao = SectionDao(transaction);
      final entryDao = EntryDao(transaction);
      final bulletDao = BulletDao(transaction);
      final source = await resumeDao.getById(id);
      if (source == null) {
        throw StateError('Resume $id does not exist.');
      }

      final duplicateId = await resumeDao.insert(
        Resume(
          title: title,
          templateId: source.templateId,
          accentColor: source.accentColor,
          headingFont: source.headingFont,
          bodyFont: source.bodyFont,
          layout: source.layout,
          updatedAt: timestamp,
          createdAt: timestamp,
        ),
      );

      final sections = await sectionDao.getByResumeId(id);
      for (final section in sections) {
        final sourceSectionId = section.id;
        if (sourceSectionId == null) {
          throw StateError('A saved section is missing its id.');
        }
        final sectionId = await sectionDao.insert(
          Section(
            resumeId: duplicateId,
            type: section.type,
            title: section.title,
            sortOrder: section.sortOrder,
            isVisible: section.isVisible,
          ),
        );
        final entries = await entryDao.getBySectionId(sourceSectionId);
        for (final entry in entries) {
          final sourceEntryId = entry.id;
          if (sourceEntryId == null) {
            throw StateError('A saved entry is missing its id.');
          }
          final entryId = await entryDao.insert(
            Entry(
              sectionId: sectionId,
              title: entry.title,
              subtitle: entry.subtitle,
              location: entry.location,
              startDate: entry.startDate,
              endDate: entry.endDate,
              isCurrent: entry.isCurrent,
              sortOrder: entry.sortOrder,
              photoPath: entry.photoPath,
              includePhoto: entry.includePhoto,
            ),
          );
          final bullets = await bulletDao.getByEntryId(sourceEntryId);
          for (final bullet in bullets) {
            await bulletDao.insert(
              Bullet(
                entryId: entryId,
                content: bullet.content,
                sortOrder: bullet.sortOrder,
              ),
            );
          }
        }
      }

      final duplicate = await resumeDao.getById(duplicateId);
      if (duplicate == null) {
        throw StateError('The duplicated resume could not be loaded.');
      }
      return duplicate;
    });
  }
}

const List<(String, String)> _defaultSections = [
  ('summary', 'Summary'),
  ('experience', 'Experience'),
  ('education', 'Education'),
  ('skills', 'Skills'),
];
