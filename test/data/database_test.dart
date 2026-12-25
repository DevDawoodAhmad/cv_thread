import 'dart:io';

import 'package:cv_thread/data/daos/app_preferences_dao.dart';
import 'package:cv_thread/data/daos/bullet_dao.dart';
import 'package:cv_thread/data/daos/bullet_library_dao.dart';
import 'package:cv_thread/data/daos/entry_dao.dart';
import 'package:cv_thread/data/daos/resume_dao.dart';
import 'package:cv_thread/data/daos/section_dao.dart';
import 'package:cv_thread/data/local/app_database.dart';
import 'package:cv_thread/data/repositories/sqlite_resume_editor_repository.dart';
import 'package:cv_thread/data/repositories/sqlite_resume_repository.dart';
import 'package:cv_thread/domain/models/bullet.dart';
import 'package:cv_thread/domain/models/entry.dart';
import 'package:cv_thread/domain/models/resume.dart';
import 'package:cv_thread/domain/models/resume_editor_data.dart';
import 'package:cv_thread/domain/models/section.dart';
import 'package:cv_thread/features/export/services/resume_docx_generator.dart';
import 'package:cv_thread/features/export/services/resume_pdf_generator.dart';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

void main() {
  late Directory temporaryDirectory;
  late AppDatabase appDatabase;
  late sqflite.Database database;
  late ResumeDao resumeDao;
  late SectionDao sectionDao;
  late EntryDao entryDao;
  late BulletDao bulletDao;
  late BulletLibraryDao bulletLibraryDao;

  setUpAll(() {
    ffi.sqfliteFfiInit();
    sqflite.databaseFactory = ffi.databaseFactoryFfi;
  });

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'cv_thread_database_test_',
    );
    appDatabase = AppDatabase.instance;
    appDatabase.setDatabasePathForTesting(
      path.join(temporaryDirectory.path, AppDatabase.databaseName),
    );
    database = await appDatabase.database;
    resumeDao = ResumeDao(database);
    sectionDao = SectionDao(database);
    entryDao = EntryDao(database);
    bulletDao = BulletDao(database);
    bulletLibraryDao = BulletLibraryDao(database);
  });

  tearDown(() async {
    await appDatabase.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test('database open future is reused after its first lazy open', () async {
    final firstOpen = appDatabase.database;
    final secondOpen = appDatabase.database;
    expect(identical(firstOpen, secondOpen), isTrue);
    expect(identical(await firstOpen, await secondOpen), isTrue);
  });

  test(
    'persists the resume hierarchy, cascades deletes, and seeds phrases',
    () async {
      final foreignKeys = await database.rawQuery('PRAGMA foreign_keys');
      expect(foreignKeys.single['foreign_keys'], 1);

      final resumeId = await resumeDao.insert(
        const Resume(
          title: 'Mobile Developer',
          templateId: 'editorial',
          accentColor: '#0E9488',
          headingFont: 'Lora',
          bodyFont: 'Inter',
          updatedAt: '2026-12-23T12:00:00.000Z',
          createdAt: '2026-12-23T12:00:00.000Z',
        ),
      );
      final sectionId = await sectionDao.insert(
        Section(
          resumeId: resumeId,
          type: 'experience',
          title: 'Experience',
          sortOrder: 0,
          isVisible: true,
        ),
      );
      final entryId = await entryDao.insert(
        Entry(
          sectionId: sectionId,
          title: 'Mobile Engineer',
          subtitle: 'Skill Studio',
          location: 'Remote',
          startDate: '2024-01',
          endDate: null,
          isCurrent: true,
          sortOrder: 0,
          photoPath: '/local/profile.jpg',
          includePhoto: true,
        ),
      );
      final bulletId = await bulletDao.insert(
        Bullet(
          entryId: entryId,
          content: 'Built reusable mobile features for Android and iOS.',
          sortOrder: 0,
        ),
      );

      expect((await resumeDao.getById(resumeId))?.title, 'Mobile Developer');
      expect((await sectionDao.getByResumeId(resumeId)).single.id, sectionId);
      final savedEntry = (await entryDao.getBySectionId(sectionId)).single;
      expect(savedEntry.isCurrent, isTrue);
      expect(savedEntry.photoPath, '/local/profile.jpg');
      expect(savedEntry.includePhoto, isTrue);
      expect((await bulletDao.getByEntryId(entryId)).single.id, bulletId);

      expect(await resumeDao.delete(resumeId), 1);
      expect(await sectionDao.getByResumeId(resumeId), isEmpty);
      expect(await entryDao.getBySectionId(sectionId), isEmpty);
      expect(await bulletDao.getByEntryId(entryId), isEmpty);

      final allPhrases = await bulletLibraryDao.getAll();
      expect(allPhrases, hasLength(20));
      const categories = [
        'Software Engineering',
        'Mobile Development',
        'Data & Analytics',
        'Product / General',
      ];
      for (final category in categories) {
        final phrases = await bulletLibraryDao.getByRoleCategory(category);
        expect(phrases, hasLength(5));
        expect(
          phrases.every(
            (phrase) =>
                phrase.roleCategory == category && phrase.isActionVerbStrong,
          ),
          isTrue,
        );
      }
    },
  );

  test('stores notification preferences locally with safe defaults', () async {
    final preferences = AppPreferencesDao(database);
    expect(await preferences.getBool('notifications_enabled'), isFalse);
    expect(await preferences.getBool('draft_reminders_enabled'), isFalse);

    await preferences.setBool('notifications_enabled', true);
    await preferences.setBool('draft_reminders_enabled', true);

    expect(await preferences.getBool('notifications_enabled'), isTrue);
    expect(await preferences.getBool('draft_reminders_enabled'), isTrue);
  });

  test(
    'Smart Phrase search matches case-insensitive word prefixes and tokens',
    () async {
      final multiTokenResults = await bulletLibraryDao.search(
        query: 'OPTIMIZED quer',
      );
      expect(multiTokenResults, hasLength(1));
      expect(
        multiTokenResults.single.content,
        contains('Optimized database queries'),
      );
      final prefixResults = await bulletLibraryDao.search(query: 'perfor');
      expect(prefixResults, isNotEmpty);
      expect(
        prefixResults.every(
          (item) =>
              item.skillTag.toLowerCase().startsWith('perfor') ||
              item.content.toLowerCase().contains('performance'),
        ),
        isTrue,
      );

      final reversedTokens = await bulletLibraryDao.search(
        query: 'AUTOMATED REPORT',
        roleCategory: 'Data & Analytics',
      );
      expect(reversedTokens, hasLength(1));
      expect(
        reversedTokens.single.content,
        contains('Automated recurring reports'),
      );
    },
  );

  test(
    'upgrades v2 preferences additively without dropping resume data',
    () async {
      final resumeId = await resumeDao.insert(
        const Resume(
          title: 'Pre-notifications resume',
          templateId: 'ats_clean',
          accentColor: '#0E9488',
          headingFont: 'Inter',
          bodyFont: 'Inter',
          updatedAt: '2026-12-24T00:00:00.000Z',
          createdAt: '2026-12-24T00:00:00.000Z',
        ),
      );
      await database.execute('DROP TABLE app_preferences');
      await database.execute('PRAGMA user_version = 2');
      await appDatabase.close();
      database = await appDatabase.database;

      expect(
        (await ResumeDao(database).getById(resumeId))?.title,
        'Pre-notifications resume',
      );
      expect(
        await AppPreferencesDao(database).getBool('notifications_enabled'),
        isFalse,
      );
      final tables = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'resumes'",
      );
      expect(tables, hasLength(1));
    },
  );

  test('creates default sections and duplicates the saved hierarchy', () async {
    final repository = SqliteResumeRepository(database);
    final original = await repository.createWithDefaultSections(
      const Resume(
        title: 'Original',
        templateId: 'editorial',
        accentColor: '#0E9488',
        headingFont: 'Lora',
        bodyFont: 'Inter',
        updatedAt: '2026-12-23T12:00:00.000Z',
        createdAt: '2026-12-23T12:00:00.000Z',
      ),
    );
    final originalSections = await sectionDao.getByResumeId(original.id!);
    expect(originalSections.map((section) => section.title), [
      'Summary',
      'Experience',
      'Education',
      'Skills',
    ]);

    final experienceSection = originalSections[1];
    final entryId = await entryDao.insert(
      Entry(
        sectionId: experienceSection.id!,
        title: 'Mobile Engineer',
        subtitle: 'Skill Studio',
        location: 'Remote',
        startDate: '2024-01',
        endDate: null,
        isCurrent: true,
        sortOrder: 0,
      ),
    );
    await bulletDao.insert(
      Bullet(
        entryId: entryId,
        content: 'Built an offline-first mobile experience.',
        sortOrder: 0,
      ),
    );

    final duplicate = await repository.duplicate(
      original.id!,
      title: 'Original copy',
      timestamp: '2026-12-24T12:00:00.000Z',
    );
    expect(duplicate.id, isNot(original.id));
    expect(duplicate.title, 'Original copy');

    final duplicateSections = await sectionDao.getByResumeId(duplicate.id!);
    expect(duplicateSections.map((section) => section.title), [
      'Summary',
      'Experience',
      'Education',
      'Skills',
    ]);
    final duplicateExperience = duplicateSections[1];
    expect(duplicateExperience.id, isNot(experienceSection.id));
    final duplicateEntries = await entryDao.getBySectionId(
      duplicateExperience.id!,
    );
    expect(duplicateEntries, hasLength(1));
    expect(duplicateEntries.single.title, 'Mobile Engineer');
    expect(duplicateEntries.single.id, isNot(entryId));
    final duplicateBullets = await bulletDao.getByEntryId(
      duplicateEntries.single.id!,
    );
    expect(duplicateBullets, hasLength(1));
    expect(
      duplicateBullets.single.content,
      'Built an offline-first mobile experience.',
    );
  });

  test('model maps preserve boolean and nullable entry fields', () {
    const entry = Entry(
      id: 8,
      sectionId: 3,
      title: 'Engineer',
      subtitle: 'Platform',
      location: 'Remote',
      startDate: '2025-01',
      endDate: null,
      isCurrent: true,
      sortOrder: 2,
      photoPath: '/local/profile.png',
      includePhoto: true,
    );

    final restored = Entry.fromMap(entry.toMap());
    final cleared = restored.copyWith(subtitle: null, endDate: '2026-01');
    final legacy = Entry.fromMap(
      entry.toMap()
        ..remove('photo_path')
        ..remove('include_photo'),
    );

    expect(restored.isCurrent, isTrue);
    expect(restored.endDate, isNull);
    expect(cleared.subtitle, isNull);
    expect(cleared.endDate, '2026-01');
    expect(restored.photoPath, '/local/profile.png');
    expect(restored.includePhoto, isTrue);
    expect(legacy.photoPath, isNull);
    expect(legacy.includePhoto, isFalse);
  });

  test(
    'custom sections retain names and order through preview and DOCX export',
    () async {
      final resume = await SqliteResumeRepository(database)
          .createWithDefaultSections(
            const Resume(
              title: 'Custom Sections',
              templateId: 'ats_clean',
              accentColor: '#0E9488',
              headingFont: 'Inter',
              bodyFont: 'Inter',
              updatedAt: '2026-12-24T00:00:00.000Z',
              createdAt: '2026-12-24T00:00:00.000Z',
            ),
          );
      final editorRepository = SqliteResumeEditorRepository(database);
      final initial = await editorRepository.load(resume.id!);
      final added = await editorRepository.addSection(resume.id!, 'Projects');
      final renamed = await editorRepository.renameSection(
        added.id!,
        'Publications',
      );
      final entry = await editorRepository.addEntry(
        Entry(
          sectionId: renamed.id!,
          title: 'Offline Resume Import',
          isCurrent: false,
          sortOrder: 0,
        ),
      );
      await editorRepository.addBullet(
        Bullet(
          entryId: entry.id!,
          content: 'Built a deterministic offline import workflow.',
          sortOrder: 0,
        ),
      );
      final education = initial.sectionOf('education')!;
      await editorRepository.addEntry(
        Entry(
          sectionId: education.section.id!,
          title: 'Systems Engineering',
          subtitle: 'Local University',
          isCurrent: false,
          sortOrder: 0,
        ),
      );
      final sectionIds = [
        renamed.id!,
        for (final section in initial.sections) section.section.id!,
      ];
      await editorRepository.reorderSections(resume.id!, sectionIds);

      final orderedData = await editorRepository.load(resume.id!);
      expect(orderedData.sections.first.section.title, 'Publications');
      expect(
        orderedData.forOutput.sections.first.section.title,
        'Publications',
      );
      await expectLater(
        editorRepository.deleteSection(renamed.id!),
        throwsA(isA<StateError>()),
      );

      final docx = await const ResumeDocxGenerator().buildDocx(orderedData);
      final archive = ZipDecoder().decodeBytes(docx);
      final documentXml = String.fromCharCodes(
        archive.findFile('word/document.xml')!.content as List<int>,
      );
      expect(documentXml, contains('PUBLICATIONS'));
      expect(
        documentXml.indexOf('PUBLICATIONS'),
        lessThan(documentXml.indexOf('EDUCATION')),
      );
      expect(
        await const ResumePdfGenerator().buildPdf(orderedData),
        isNotEmpty,
      );

      await editorRepository.deleteEntry(entry.id!);
      await editorRepository.deleteSection(renamed.id!);
      expect(
        (await editorRepository.load(
          resume.id!,
        )).sections.any((section) => section.section.id == renamed.id),
        isFalse,
      );
    },
  );

  test('imports resume hierarchy into a new ordered SQLite draft', () async {
    final imported = ResumeEditorData(
      resume: const Resume(
        title: 'Imported systems CV',
        templateId: 'ats_clean',
        accentColor: '#1E3A5F',
        headingFont: 'Inter',
        bodyFont: 'Inter',
        updatedAt: '2026-01-01T00:00:00.000Z',
        createdAt: '2025-01-01T00:00:00.000Z',
      ),
      sections: [
        ResumeEditorSection(
          section: const Section(
            resumeId: 0,
            type: 'personal',
            title: 'Personal',
            sortOrder: 1,
            isVisible: true,
          ),
          entries: [
            ResumeEditorEntry(
              entry: const Entry(
                sectionId: 0,
                title: 'Alex Engineer',
                isCurrent: false,
                sortOrder: 0,
              ),
              bullets: const [],
            ),
          ],
        ),
        ResumeEditorSection(
          section: const Section(
            resumeId: 0,
            type: 'custom',
            title: 'Projects',
            sortOrder: 0,
            isVisible: true,
          ),
          entries: [
            ResumeEditorEntry(
              entry: const Entry(
                sectionId: 0,
                title: 'Offline CV import',
                isCurrent: false,
                sortOrder: 0,
              ),
              bullets: const [
                Bullet(
                  entryId: 0,
                  content: 'Preserved through a local database transaction.',
                  sortOrder: 0,
                ),
              ],
            ),
          ],
        ),
      ],
    );

    final created = await SqliteResumeRepository(
      database,
    ).createFromImport(imported);
    final loaded = await SqliteResumeEditorRepository(
      database,
    ).load(created.id!);

    expect(created.title, 'Imported systems CV');
    expect(loaded.sections.first.section.title, 'Projects');
    expect(
      loaded.sections.first.entries.single.bullets.single.content,
      'Preserved through a local database transaction.',
    );
    expect(
      loaded.sections.first.entries.single.entry.id,
      isNot(imported.sections.last.entries.single.entry.id),
    );
  });
}
