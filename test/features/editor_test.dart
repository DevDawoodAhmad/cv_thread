import 'dart:io';

import 'package:cv_thread/core/theme/app_theme.dart';
import 'package:cv_thread/data/daos/bullet_library_dao.dart';
import 'package:cv_thread/data/local/app_database.dart';
import 'package:cv_thread/data/repositories/sqlite_bullet_library_repository.dart';
import 'package:cv_thread/data/repositories/sqlite_resume_editor_repository.dart';
import 'package:cv_thread/data/repositories/sqlite_resume_repository.dart';
import 'package:cv_thread/domain/models/bullet.dart';
import 'package:cv_thread/domain/models/bullet_library_item.dart';
import 'package:cv_thread/domain/models/entry.dart';
import 'package:cv_thread/domain/models/personal_details.dart';
import 'package:cv_thread/domain/models/resume.dart';
import 'package:cv_thread/domain/models/resume_editor_data.dart';
import 'package:cv_thread/domain/models/section.dart';
import 'package:cv_thread/domain/repositories/bullet_library_repository.dart';
import 'package:cv_thread/domain/repositories/resume_repository.dart';
import 'package:cv_thread/domain/repositories/resume_editor_repository.dart';
import 'package:cv_thread/features/editor/presentation/editor_providers.dart';
import 'package:cv_thread/features/editor/user_details_editor_screen.dart';
import 'package:cv_thread/features/resumes_list/presentation/resumes_providers.dart';
import 'package:cv_thread/features/shell/main_shell_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

const _testResumeId = 41;
const _phrases = [
  BulletLibraryItem(
    id: 1,
    roleCategory: 'Software Engineering',
    skillTag: 'Testing',
    content: 'Automated tests for essential service workflows.',
    isActionVerbStrong: true,
  ),
  BulletLibraryItem(
    id: 2,
    roleCategory: 'Mobile Development',
    skillTag: 'Flutter',
    content: 'Built accessible Flutter features for mobile customers.',
    isActionVerbStrong: true,
  ),
  BulletLibraryItem(
    id: 3,
    roleCategory: 'Data & Analytics',
    skillTag: 'SQL',
    content: 'Analyzed product data to uncover user trends.',
    isActionVerbStrong: true,
  ),
  BulletLibraryItem(
    id: 4,
    roleCategory: 'Product / General',
    skillTag: 'Planning',
    content: 'Prioritized cross-functional work around user needs.',
    isActionVerbStrong: true,
  ),
];

void main() {
  setUpAll(() {
    ffi.sqfliteFfiInit();
    sqflite.databaseFactory = ffi.databaseFactoryFfi;
  });

  testWidgets('five-step editor leaves template switching to Preview', (
    tester,
  ) async {
    final editorRepository = _MemoryResumeEditorRepository();
    await _mountEditor(tester, editorRepository);

    expect(find.byKey(const ValueKey('bottom_template_strip')), findsNothing);
    expect(find.byKey(const ValueKey('editor-step-personal')), findsOneWidget);
    expect(find.text('Personal details'), findsOneWidget);
    expect(editorRepository.resume.templateId, 'editorial');
    expect(tester.takeException(), isNull);
  });

  testWidgets('role recommendations remain within a narrow editor viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _mountEditor(tester, _MemoryResumeEditorRepository());
    final headline = find.byKey(const ValueKey('personal_headline'));
    await tester.ensureVisible(headline);
    await tester.enterText(
      headline,
      'Senior Electrical Power Systems Engineer with extensive experience',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('role_recommendations')),
    );

    expect(find.byKey(const ValueKey('role_recommendations')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom sections can be named and opened in the editor', (
    tester,
  ) async {
    final editorRepository = _MemoryResumeEditorRepository();
    await _mountEditor(tester, editorRepository);

    await tester.tap(find.byKey(const ValueKey('manage_resume_sections')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add_custom_section')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Patents');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Patents'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Patents'));
    await tester.pumpAndSettle();
    expect(find.text('Add entries to Patents.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('add-entry-custom')));
    await tester.pumpAndSettle();
    final customEntryId = editorRepository.entriesFor('custom').single.id!;
    expect(find.byKey(ValueKey('entry-$customEntryId-title')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('manage_resume_sections')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('rename-section-6')),
      120,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('resume_section_order_list')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.drag(
      find.byKey(const ValueKey('resume_section_order_list')),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('rename-section-6')))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.byKey(const ValueKey('rename-section-6')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Patents & Awards');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Patents & Awards'), findsWidgets);
    final deleteButton = tester.widget<IconButton>(
      find.byKey(const ValueKey('delete-section-6')),
    );
    expect(deleteButton.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stepper saves current experience entries to the repository', (
    tester,
  ) async {
    final editorRepository = _MemoryResumeEditorRepository();
    await _mountEditor(tester, editorRepository);

    await tester.tap(find.byKey(const ValueKey('editor-step-experience')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-entry-experience')));
    await tester.pumpAndSettle();

    final entry = editorRepository.entriesFor('experience').single;
    await tester.ensureVisible(find.byKey(ValueKey('entry-${entry.id}-title')));
    await tester.enterText(
      find.byKey(ValueKey('entry-${entry.id}-title')),
      'Mobile Engineer',
    );
    await tester.enterText(
      find.byKey(ValueKey('entry-${entry.id}-subtitle')),
      'Skill Studio',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('currently_work_here')),
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();

    final saved = editorRepository.entriesFor('experience').single;
    expect(saved.title, 'Mobile Engineer');
    expect(saved.subtitle, 'Skill Studio');
    expect(saved.isCurrent, isTrue);
    expect(saved.endDate, isNull);
    expect(find.text('Skills'), findsWidgets);
  });

  testWidgets('date fields use the themed picker and save a month value', (
    tester,
  ) async {
    final editorRepository = _MemoryResumeEditorRepository();
    await _mountEditor(tester, editorRepository);

    await tester.tap(find.byKey(const ValueKey('editor-step-experience')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-entry-experience')));
    await tester.pumpAndSettle();

    final entry = editorRepository.entriesFor('experience').single;
    final startDateField = find.byKey(ValueKey('entry-${entry.id}-startDate'));
    await tester.ensureVisible(startDateField);
    expect(tester.widget<TextField>(startDateField).readOnly, isTrue);
    await tester.tap(startDateField);
    await tester.pumpAndSettle();
    expect(find.text('Select start date'), findsOneWidget);
    final pickerTheme = tester
        .widgetList<Theme>(find.byType(Theme))
        .map((theme) => theme.data.datePickerTheme)
        .firstWhere((theme) => theme.dayForegroundColor != null);
    final selectedForeground = pickerTheme.dayForegroundColor!.resolve({
      WidgetState.selected,
    })!;
    final selectedBackground = pickerTheme.dayBackgroundColor!.resolve({
      WidgetState.selected,
    })!;
    expect(
      (selectedForeground.computeLuminance() -
              selectedBackground.computeLuminance())
          .abs(),
      greaterThan(0.5),
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(startDateField).controller!.text,
      matches(RegExp(r'^[A-Z][a-z]{2} \d{4}$')),
    );

    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();
    expect(
      editorRepository.entriesFor('experience').single.startDate,
      matches(RegExp(r'^\d{4}-\d{2}$')),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('education date errors and gap warnings are non-blocking', (
    tester,
  ) async {
    final editorRepository = _MemoryResumeEditorRepository();
    final education = await editorRepository.addEntry(
      Entry(
        sectionId: 2,
        title: 'Applied Computing',
        subtitle: 'North University',
        startDate: '2025-01',
        endDate: '2024-01',
        isCurrent: false,
        sortOrder: 0,
      ),
    );
    await _mountEditor(tester, editorRepository);

    await tester.tap(find.byKey(const ValueKey('editor-step-education')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('education_gap_warnings')),
      findsOneWidget,
    );

    final endDateField = find.byKey(ValueKey('entry-${education.id}-endDate'));
    await tester.ensureVisible(endDateField);
    await tester.tap(endDateField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(endDateField).decoration?.errorText,
      'End date cannot be before the start date.',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'phrase sheet filters by category and inserts into active entry',
    (tester) async {
      final editorRepository = _MemoryResumeEditorRepository();
      await _mountEditor(tester, editorRepository);

      await tester.tap(find.byKey(const ValueKey('editor-step-experience')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('add-entry-experience')));
      await tester.pumpAndSettle();

      final entry = editorRepository.entriesFor('experience').single;
      await tester.ensureVisible(
        find.byKey(const ValueKey('smart_phrases_button')),
      );
      await tester.tap(find.byKey(const ValueKey('smart_phrases_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Mobile Development'));
      await tester.pumpAndSettle();
      expect(
        find.text('Built accessible Flutter features for mobile customers.'),
        findsOneWidget,
      );
      expect(
        find.text('Automated tests for essential service workflows.'),
        findsNothing,
      );

      await tester.enterText(
        find.byKey(const ValueKey('phrase_search_field')),
        'no matching phrase',
      );
      await tester.pumpAndSettle();
      expect(find.text('No phrases match this search.'), findsOneWidget);
      expect(find.textContaining('Try shorter word prefixes'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('phrase_search_field')),
        '',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.text('Built accessible Flutter features for mobile customers.'),
      );
      await tester.pumpAndSettle();

      expect(
        editorRepository.bulletsFor(entry.id!).single.content,
        'Built accessible Flutter features for mobile customers.',
      );
    },
  );

  testWidgets('a local phrase can replace an inline bracket placeholder', (
    tester,
  ) async {
    final editorRepository = _MemoryResumeEditorRepository();
    final experience = await editorRepository.addEntry(
      Entry(
        sectionId: 3,
        title: 'Mobile Developer',
        sortOrder: 0,
        isCurrent: false,
      ),
    );
    final bullet = await editorRepository.addBullet(
      Bullet(
        entryId: experience.id!,
        content: 'Improved performance by [X%].',
        sortOrder: 0,
      ),
    );
    await _mountEditor(tester, editorRepository);

    await tester.tap(find.byKey(const ValueKey('editor-step-experience')));
    await tester.pumpAndSettle();
    final replaceButton = find.byKey(
      ValueKey('replace-placeholder-${bullet.id}'),
    );
    await tester.ensureVisible(replaceButton);
    await tester.tap(replaceButton);
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Automated tests for essential service workflows.'),
    );
    await tester.pumpAndSettle();

    final bulletField = find.byKey(ValueKey('bullet-field-${bullet.id}'));
    expect(
      tester.widget<TextFormField>(bulletField).controller!.text,
      'Improved performance by Automated tests for essential service workflows.',
    );
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();
    expect(
      editorRepository.bulletsFor(experience.id!).single.content,
      'Improved performance by Automated tests for essential service workflows.',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Create tab and Home open the full user details editor', (
    tester,
  ) async {
    final resumeRepository = _MemoryResumeRepository();
    final editorRepository = _MemoryResumeEditorRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          resumeRepositoryProvider.overrideWith(
            (ref) async => resumeRepository,
          ),
          resumeEditorRepositoryProvider.overrideWith(
            (ref) async => editorRepository,
          ),
          bulletLibraryRepositoryProvider.overrideWith(
            (ref) async => _MemoryBulletLibraryRepository(),
          ),
        ],
        child: MaterialApp(theme: AppTheme.dark, home: const MainShellScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('main_navigation')),
        matching: find.text('Create'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('create_title_field')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.byKey(const ValueKey('create_title_field')),
      'QA Engineer',
    );
    await tester.tap(find.text('Create and open Editor'));
    await tester.pumpAndSettle();
    expect(find.text('User Details'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(300, 450), const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.tap(find.text('QA Engineer'));
    await tester.pumpAndSettle();
    expect(find.text('User Details'), findsOneWidget);
  });

  test(
    'SQLite editor retains legacy content and adds the five default sections',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'cv_thread_editor_test_',
      );
      final appDatabase = AppDatabase.instance;
      appDatabase.setDatabasePathForTesting(
        path.join(temporaryDirectory.path, AppDatabase.databaseName),
      );
      final database = await appDatabase.database;
      try {
        final resume = await SqliteResumeRepository(database)
            .createWithDefaultSections(
              const Resume(
                title: 'Legacy resume',
                templateId: 'editorial',
                accentColor: '#0E9488',
                headingFont: 'Lora',
                bodyFont: 'Inter',
                updatedAt: '2026-12-23T12:00:00.000Z',
                createdAt: '2026-12-23T12:00:00.000Z',
              ),
            );
        final legacySummary = (await database.query(
          'sections',
          where: 'resume_id = ? AND type = ?',
          whereArgs: [resume.id, 'summary'],
        )).single;
        final legacySummaryId = legacySummary['id'] as int;
        final legacyEntryId = await database.insert('entries', {
          'section_id': legacySummaryId,
          'title': 'Existing summary',
          'subtitle': null,
          'location': null,
          'start_date': null,
          'end_date': null,
          'is_current': 0,
          'sort_order': 0,
        });

        final repository = SqliteResumeEditorRepository(database);
        final loaded = await repository.load(resume.id!);
        expect(loaded.sections.map((section) => section.section.type), [
          'personal',
          'education',
          'experience',
          'skills',
          'extras',
        ]);
        expect(
          loaded.sectionOf('personal')!.entries.single.entry.id,
          legacyEntryId,
        );
        expect(
          loaded.sectionOf('personal')!.entries.single.entry.title,
          'Existing summary',
        );

        final matches = await SqliteBulletLibraryRepository(
          BulletLibraryDao(database),
        ).search(roleCategory: 'Mobile Development', query: 'SQLite');
        expect(matches, hasLength(1));
        expect(matches.single.roleCategory, 'Mobile Development');
      } finally {
        await appDatabase.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );
}

Future<void> _mountEditor(
  WidgetTester tester,
  _MemoryResumeEditorRepository editorRepository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        resumeEditorRepositoryProvider.overrideWith(
          (ref) async => editorRepository,
        ),
        bulletLibraryRepositoryProvider.overrideWith(
          (ref) async => _MemoryBulletLibraryRepository(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: const UserDetailsEditorScreen(resumeId: _testResumeId),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _MemoryResumeEditorRepository implements ResumeEditorRepository {
  Resume resume = const Resume(
    id: _testResumeId,
    title: 'Editor test resume',
    templateId: 'editorial',
    accentColor: '#0E9488',
    headingFont: 'Lora',
    bodyFont: 'Inter',
    updatedAt: '2026-12-23T12:00:00.000Z',
    createdAt: '2026-12-23T12:00:00.000Z',
  );
  final List<Section> _sections = [
    for (var index = 0; index < 5; index++)
      Section(
        id: index + 1,
        resumeId: _testResumeId,
        type: const [
          'personal',
          'education',
          'experience',
          'skills',
          'extras',
        ][index],
        title: const [
          'Personal',
          'Education',
          'Experience',
          'Skills',
          'Extras',
        ][index],
        sortOrder: index,
        isVisible: true,
      ),
  ];
  final Map<int, List<Entry>> _entries = {};
  final Map<int, List<Bullet>> _bullets = {};
  int _nextEntryId = 100;
  int _nextBulletId = 200;

  List<Entry> entriesFor(String type) {
    final section = _sections.firstWhere((item) => item.type == type);
    return List.of(_entries[section.id] ?? const []);
  }

  List<Bullet> bulletsFor(int entryId) =>
      List.of(_bullets[entryId] ?? const []);

  @override
  Future<ResumeEditorData> load(int resumeId) async {
    if (resumeId != _testResumeId) {
      throw StateError('Unknown test resume $resumeId.');
    }
    return ResumeEditorData(
      resume: resume,
      sections: [
        for (final section in _sections)
          ResumeEditorSection(
            section: section,
            entries: [
              for (final entry in _entries[section.id] ?? const [])
                ResumeEditorEntry(
                  entry: entry,
                  bullets: _bullets[entry.id] ?? const [],
                ),
            ],
          ),
      ],
    );
  }

  @override
  Future<Resume> updateResume(Resume updated) async {
    resume = updated;
    return updated;
  }

  @override
  Future<Entry> addEntry(Entry entry) async {
    final created = entry.copyWith(id: _nextEntryId++);
    (_entries[entry.sectionId] ??= []).add(created);
    return created;
  }

  @override
  Future<Entry> updateEntry(Entry entry) async {
    final id = entry.id!;
    final collection = _entries[entry.sectionId]!;
    collection[collection.indexWhere((candidate) => candidate.id == id)] =
        entry;
    return entry;
  }

  @override
  Future<void> deleteEntry(int entryId) async {
    for (final entries in _entries.values) {
      entries.removeWhere((entry) => entry.id == entryId);
    }
    _bullets.remove(entryId);
  }

  @override
  Future<Bullet> addBullet(Bullet bullet) async {
    final created = bullet.copyWith(id: _nextBulletId++);
    (_bullets[bullet.entryId] ??= []).add(created);
    return created;
  }

  @override
  Future<Bullet> updateBullet(Bullet bullet) async {
    final list = _bullets[bullet.entryId]!;
    final index = list.indexWhere((candidate) => candidate.id == bullet.id);
    list[index] = bullet;
    return bullet;
  }

  @override
  Future<void> deleteBullet(int bulletId) async {
    for (final bullets in _bullets.values) {
      bullets.removeWhere((bullet) => bullet.id == bulletId);
    }
  }

  @override
  Future<void> savePersonalDetails(
    int resumeId,
    PersonalDetails details,
  ) async {
    final section = _sections.firstWhere((item) => item.type == 'personal');
    final existing = _entries[section.id];
    final entry = Entry(
      id: existing?.isNotEmpty == true ? existing!.first.id : _nextEntryId++,
      sectionId: section.id!,
      title: details.fullName,
      subtitle: details.headline,
      location: details.location,
      isCurrent: false,
      sortOrder: 0,
    );
    _entries[section.id!] = [entry];
  }

  @override
  Future<Section> addSection(int resumeId, String title) async {
    final section = Section(
      id: _sections.map((item) => item.id!).reduce((a, b) => a > b ? a : b) + 1,
      resumeId: resumeId,
      type: 'custom',
      title: title,
      sortOrder: _sections.length,
      isVisible: true,
    );
    _sections.add(section);
    return section;
  }

  @override
  Future<Section> renameSection(int sectionId, String title) async {
    final index = _sections.indexWhere((section) => section.id == sectionId);
    final renamed = _sections[index].copyWith(title: title);
    _sections[index] = renamed;
    return renamed;
  }

  @override
  Future<void> deleteSection(int sectionId) async {
    _sections.removeWhere((section) => section.id == sectionId);
    _entries.remove(sectionId);
  }

  @override
  Future<void> reorderSections(int resumeId, List<int> sectionIds) async {
    final byId = {for (final section in _sections) section.id!: section};
    for (var index = 0; index < sectionIds.length; index++) {
      final id = sectionIds[index];
      final old = byId[id]!;
      _sections[_sections.indexOf(old)] = old.copyWith(sortOrder: index);
    }
    _sections.sort(
      (first, second) => first.sortOrder.compareTo(second.sortOrder),
    );
  }
}

class _MemoryResumeRepository implements ResumeRepository {
  final List<Resume> _resumes = [];
  int _nextId = _testResumeId;

  @override
  Future<int> insert(Resume resume) async {
    final id = _nextId++;
    _resumes.add(resume.copyWith(id: id));
    return id;
  }

  @override
  Future<Resume> createWithDefaultSections(Resume resume) async {
    final id = await insert(resume);
    return (await getById(id))!;
  }

  @override
  Future<Resume?> getById(int id) async {
    for (final resume in _resumes) {
      if (resume.id == id) {
        return resume;
      }
    }
    return null;
  }

  @override
  Future<List<Resume>> getAll() async => List.of(_resumes);

  @override
  Future<int> update(Resume resume) async {
    final id = resume.id;
    if (id == null) {
      throw ArgumentError.value(id, 'resume.id');
    }
    final index = _resumes.indexWhere((candidate) => candidate.id == id);
    if (index == -1) {
      return 0;
    }
    _resumes[index] = resume;
    return 1;
  }

  @override
  Future<int> delete(int id) async {
    final previousLength = _resumes.length;
    _resumes.removeWhere((resume) => resume.id == id);
    return previousLength - _resumes.length;
  }

  @override
  Future<Resume> duplicate(
    int id, {
    required String title,
    required String timestamp,
  }) async {
    final source = await getById(id);
    if (source == null) {
      throw StateError('Resume $id does not exist.');
    }
    final newId = await insert(
      Resume(
        title: title,
        templateId: source.templateId,
        accentColor: source.accentColor,
        headingFont: source.headingFont,
        bodyFont: source.bodyFont,
        updatedAt: timestamp,
        createdAt: timestamp,
      ),
    );
    return (await getById(newId))!;
  }
}

class _MemoryBulletLibraryRepository implements BulletLibraryRepository {
  @override
  Future<int> insert(BulletLibraryItem item) async =>
      throw UnimplementedError();

  @override
  Future<BulletLibraryItem?> getById(int id) async {
    for (final item in _phrases) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<List<BulletLibraryItem>> getAll() async => _phrases;

  @override
  Future<List<BulletLibraryItem>> getByRoleCategory(
    String roleCategory,
  ) async =>
      _phrases.where((item) => item.roleCategory == roleCategory).toList();

  @override
  Future<List<BulletLibraryItem>> getBySkillTag(String skillTag) async =>
      _phrases.where((item) => item.skillTag == skillTag).toList();

  @override
  Future<List<BulletLibraryItem>> search({
    String? roleCategory,
    String? query,
  }) async {
    final term = query?.trim().toLowerCase() ?? '';
    return _phrases.where((item) {
      final categoryMatches =
          roleCategory == null || item.roleCategory == roleCategory;
      final queryMatches =
          term.isEmpty ||
          item.content.toLowerCase().contains(term) ||
          item.skillTag.toLowerCase().contains(term);
      return categoryMatches && queryMatches;
    }).toList();
  }

  @override
  Future<int> update(BulletLibraryItem item) async =>
      throw UnimplementedError();

  @override
  Future<int> delete(int id) async => throw UnimplementedError();
}
