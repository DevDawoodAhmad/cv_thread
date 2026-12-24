import 'dart:io';

import 'package:cv_thread/data/daos/app_preferences_dao.dart';
import 'package:cv_thread/data/daos/bullet_dao.dart';
import 'package:cv_thread/data/daos/bullet_library_dao.dart';
import 'package:cv_thread/data/daos/entry_dao.dart';
import 'package:cv_thread/data/daos/resume_dao.dart';
import 'package:cv_thread/data/daos/section_dao.dart';
import 'package:cv_thread/data/local/app_database.dart';
import 'package:cv_thread/data/repositories/sqlite_resume_repository.dart';
import 'package:cv_thread/domain/models/bullet.dart';
import 'package:cv_thread/domain/models/entry.dart';
import 'package:cv_thread/domain/models/resume.dart';
import 'package:cv_thread/domain/models/section.dart';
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
}
