import 'package:cv_thread/core/theme/app_theme.dart';
import 'package:cv_thread/domain/models/bullet.dart';
import 'package:cv_thread/domain/models/entry.dart';
import 'package:cv_thread/domain/models/personal_details.dart';
import 'package:cv_thread/domain/models/resume.dart';
import 'package:cv_thread/domain/models/resume_editor_data.dart';
import 'package:cv_thread/domain/models/section.dart';
import 'package:cv_thread/domain/repositories/resume_editor_repository.dart';
import 'package:cv_thread/domain/repositories/resume_repository.dart';
import 'package:cv_thread/features/editor/presentation/editor_providers.dart';
import 'package:cv_thread/features/editor/user_details_editor_screen.dart';
import 'package:cv_thread/features/onboarding/onboarding_screen.dart';
import 'package:cv_thread/features/resumes_list/presentation/resumes_providers.dart';
import 'package:cv_thread/features/resumes_list/resumes_home_screen.dart';
import 'package:cv_thread/features/shell/main_shell_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Home smart tool cards have equal heights on narrow screens', (
      tester,
      ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          resumeRepositoryProvider.overrideWith(
                (ref) async => _MemoryResumeRepository(),
          ),
        ],
        child: MaterialApp(theme: AppTheme.dark, home: ResumesHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final phraseCard = tester.getSize(
      find.byKey(const ValueKey('home_smart_phrase_card')),
    );
    final atsCard = tester.getSize(
      find.byKey(const ValueKey('home_ats_checker_card')),
    );
    expect(phraseCard.height, atsCard.height);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty state creates a resume and default sections', (
      tester,
      ) async {
    final repository = _MemoryResumeRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          resumeRepositoryProvider.overrideWith((ref) async => repository),
          resumeEditorRepositoryProvider.overrideWith(
                (ref) async => _MemoryResumeEditorRepository(repository),
          ),
        ],
        child: MaterialApp(theme: AppTheme.dark, home: ResumesHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No resumes yet'), findsOneWidget);
    await tester.tap(find.text('Create a new CV'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Product Designer');
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('template-card-minimal')));
    await tester.tap(find.byKey(const ValueKey('confirm_template_first')));
    await tester.pumpAndSettle();

    final created = (await repository.getAll()).single;
    expect(created.templateId, 'minimal');
    expect(repository.sectionsFor(created.id!), hasLength(4));
    expect(find.byType(UserDetailsEditorScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('editor-step-personal')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding navigates directly to Home without auth', (
      tester,
      ) async {
    final repository = _MemoryResumeRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          resumeRepositoryProvider.overrideWith((ref) async => repository),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          initialRoute: '/onboarding',
          routes: {
            '/onboarding': (context) => const OnboardingScreen(),
            '/home': (context) => const MainShellScreen(),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('onboarding_skip')));
    await tester.pumpAndSettle();

    expect(find.text('Good evening'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });
}

class _MemoryResumeEditorRepository implements ResumeEditorRepository {
  const _MemoryResumeEditorRepository(this.resumeRepository);

  final _MemoryResumeRepository resumeRepository;

  @override
  Future<ResumeEditorData> load(int resumeId) async {
    final resume = await resumeRepository.getById(resumeId);
    if (resume == null) {
      throw StateError('Unknown test resume $resumeId.');
    }
    return ResumeEditorData(
      resume: resume,
      sections: [
        for (final section in resumeRepository.sectionsFor(resumeId))
          ResumeEditorSection(section: section, entries: const []),
      ],
    );
  }

  @override
  Future<Resume> updateResume(Resume resume) => throw UnimplementedError();

  @override
  Future<Entry> addEntry(Entry entry) => throw UnimplementedError();

  @override
  Future<Entry> updateEntry(Entry entry) => throw UnimplementedError();

  @override
  Future<void> deleteEntry(int entryId) => throw UnimplementedError();

  @override
  Future<Bullet> addBullet(Bullet bullet) => throw UnimplementedError();

  @override
  Future<Bullet> updateBullet(Bullet bullet) => throw UnimplementedError();

  @override
  Future<void> deleteBullet(int bulletId) => throw UnimplementedError();

  @override
  Future<void> savePersonalDetails(int resumeId, PersonalDetails details) =>
      throw UnimplementedError();

  @override
  Future<Section> addSection(int resumeId, String title) =>
      throw UnimplementedError();

  @override
  Future<Section> renameSection(int sectionId, String title) =>
      throw UnimplementedError();

  @override
  Future<void> deleteSection(int sectionId) => throw UnimplementedError();

  @override
  Future<void> reorderSections(int resumeId, List<int> sectionIds) =>
      throw UnimplementedError();
}

class _MemoryResumeRepository implements ResumeRepository {
  final List<Resume> _resumes = [];
  final Map<int, List<Section>> _sections = {};
  int _nextId = 1;

  List<Section> sectionsFor(int resumeId) => _sections[resumeId] ?? [];

  @override
  Future<int> insert(Resume resume) async {
    final id = _nextId++;
    _resumes.add(resume.copyWith(id: id));
    return id;
  }

  @override
  Future<Resume> createWithDefaultSections(Resume resume) async {
    final id = await insert(resume);
    _sections[id] = [
      Section(
        resumeId: id,
        type: 'summary',
        title: 'Summary',
        sortOrder: 0,
        isVisible: true,
      ),
      Section(
        resumeId: id,
        type: 'experience',
        title: 'Experience',
        sortOrder: 1,
        isVisible: true,
      ),
      Section(
        resumeId: id,
        type: 'education',
        title: 'Education',
        sortOrder: 2,
        isVisible: true,
      ),
      Section(
        resumeId: id,
        type: 'skills',
        title: 'Skills',
        sortOrder: 3,
        isVisible: true,
      ),
    ];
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
  Future<List<Resume>> getAll() async {
    return List<Resume>.of(_resumes)
      ..sort((first, second) => second.updatedAt.compareTo(first.updatedAt));
  }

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
    final index = _resumes.indexWhere((resume) => resume.id == id);
    if (index == -1) {
      return 0;
    }
    _resumes.removeAt(index);
    _sections.remove(id);
    return 1;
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
    final duplicate = Resume(
      title: title,
      templateId: source.templateId,
      accentColor: source.accentColor,
      headingFont: source.headingFont,
      bodyFont: source.bodyFont,
      updatedAt: timestamp,
      createdAt: timestamp,
    );
    final newId = await insert(duplicate);
    _sections[newId] = [
      for (final section in sectionsFor(id))
        Section(
          resumeId: newId,
          type: section.type,
          title: section.title,
          sortOrder: section.sortOrder,
          isVisible: section.isVisible,
        ),
    ];
    return (await getById(newId))!;
  }
}
