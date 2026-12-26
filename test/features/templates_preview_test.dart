import 'package:cv_thread/core/theme/app_theme.dart';
import 'package:cv_thread/domain/models/bullet.dart';
import 'package:cv_thread/domain/models/entry.dart';
import 'package:cv_thread/domain/models/personal_details.dart';
import 'package:cv_thread/domain/models/resume.dart';
import 'package:cv_thread/domain/models/resume_editor_data.dart';
import 'package:cv_thread/domain/models/section.dart';
import 'package:cv_thread/domain/repositories/resume_editor_repository.dart';
import 'package:cv_thread/features/editor/presentation/editor_providers.dart';
import 'package:cv_thread/features/preview/resume_preview_screen.dart';
import 'package:cv_thread/features/preview/widgets/resume_document_preview.dart';
import 'package:cv_thread/features/templates/template_catalog.dart';
import 'package:cv_thread/features/templates/template_selection_screen.dart';
import 'package:cv_thread/features/templates/widgets/template_miniature.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _resumeId = 72;

void main() {
  // Widget tests have no PDF rasteriser.
  setUp(() {
    ResumeDocumentPreview.renderer = (data, textScale) async => [];
  });
  tearDown(() {
    ResumeDocumentPreview.renderer = ResumeDocumentPreview.renderPdfPages;
  });

  testWidgets('all template miniatures fit compact mobile card constraints', (
      tester,
      ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Wrap(
            children: [
              for (final template in cvTemplateOptions)
                SizedBox(
                  width: 80,
                  height: 82,
                  child: TemplateMiniature(
                    templateId: template.id,
                    accentColor: const Color(0xFF2DD4BF),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('template picker fits its complete catalog on narrow screens', (
      tester,
      ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _testApp(
        _MemoryResumeEditorRepository(),
        const TemplateSelectionScreen(resumeId: _resumeId),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('template-card-modern')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('template-card-photo_header')),
      150,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('template_grid')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('template-card-photo_header')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('sidebar preview wraps long education and contact values', (
      tester,
      ) async {
    final personal = Section(
      id: 1,
      resumeId: _resumeId,
      type: 'personal',
      title: 'Personal',
      sortOrder: 0,
      isVisible: true,
    );
    final education = Section(
      id: 2,
      resumeId: _resumeId,
      type: 'education',
      title: 'Education',
      sortOrder: 1,
      isVisible: true,
    );
    final document = ResumeEditorData(
      resume: const Resume(
        id: _resumeId,
        title: 'Long CV',
        templateId: 'executive',
        accentColor: '#0E9488',
        headingFont: 'Lora',
        bodyFont: 'Inter',
        updatedAt: '2026-01-01',
        createdAt: '2026-01-01',
      ),
      sections: [
        ResumeEditorSection(
          section: personal,
          entries: [
            ResumeEditorEntry(
              entry: Entry(
                id: 1,
                sectionId: 1,
                title: 'Alexandria Long-Name Example',
                isCurrent: false,
                sortOrder: 0,
              ),
              bullets: const [
                Bullet(
                  id: 1,
                  entryId: 1,
                  content:
                  'Email: extremelylongaddresswithoutbreakpoints0123456789@example-organization.org',
                  sortOrder: 0,
                ),
              ],
            ),
          ],
        ),
        ResumeEditorSection(
          section: education,
          entries: [
            ResumeEditorEntry(
              entry: Entry(
                id: 2,
                sectionId: 2,
                title: 'Bachelor of Science in Applied Computer Science',
                subtitle:
                'International Institute of Advanced Computational Studies',
                isCurrent: false,
                sortOrder: 0,
              ),
              bullets: const [],
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              child: ResumeDocumentPreview(document: document),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('choosing a template saves it and opens the live preview', (
      tester,
      ) async {
    final repository = _MemoryResumeEditorRepository();
    await tester.pumpWidget(
      _testApp(repository, const TemplateSelectionScreen(resumeId: _resumeId)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('template-card-minimal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('use_template_button')));
    await tester.pumpAndSettle();

    expect(repository.resume.templateId, 'minimal');
    expect(find.text('Preview'), findsOneWidget);
    expect(find.byType(ResumeDocumentPreview), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('accent and heading font changes persist and update preview', (
      tester,
      ) async {
    final repository = _MemoryResumeEditorRepository();
    await tester.pumpWidget(
      _testApp(repository, const ResumePreviewScreen(resumeId: _resumeId)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('accent-0E9488')));
    await tester.pumpAndSettle();
    expect(repository.resume.accentColor, '#0E9488');
    expect(
      tester
          .widget<ResumeDocumentPreview>(find.byType(ResumeDocumentPreview))
          .document
          .resume
          .accentColor,
      '#0E9488',
    );

    await tester.tap(find.byKey(const ValueKey('style-tab-font')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('heading-font-inter')));
    await tester.pumpAndSettle();

    expect(repository.resume.headingFont, 'Inter');
    expect(
      tester
          .widget<ResumeDocumentPreview>(find.byType(ResumeDocumentPreview))
          .document
          .resume
          .headingFont,
      'Inter',
    );
    expect(tester.takeException(), isNull);
  });
}

Widget _testApp(_MemoryResumeEditorRepository repository, Widget home) {
  return ProviderScope(
    overrides: [
      resumeEditorRepositoryProvider.overrideWith((ref) async => repository),
    ],
    child: MaterialApp(theme: AppTheme.dark, home: home),
  );
}

class _MemoryResumeEditorRepository implements ResumeEditorRepository {
  Resume resume = const Resume(
    id: _resumeId,
    title: 'Preview test resume',
    templateId: 'modern',
    accentColor: '#2DD4BF',
    headingFont: 'Plus Jakarta Sans',
    bodyFont: 'Inter',
    updatedAt: '2026-01-01T00:00:00.000Z',
    createdAt: '2026-01-01T00:00:00.000Z',
  );

  final List<Section> _sections = [
    for (var index = 0; index < 5; index++)
      Section(
        id: index + 1,
        resumeId: _resumeId,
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

  @override
  Future<ResumeEditorData> load(int resumeId) async {
    if (resumeId != _resumeId) {
      throw StateError('Unknown test resume $resumeId.');
    }
    return ResumeEditorData(
      resume: resume,
      sections: [
        for (final section in _sections)
          ResumeEditorSection(section: section, entries: const []),
      ],
    );
  }

  @override
  Future<Resume> updateResume(Resume updated) async {
    resume = updated;
    return updated;
  }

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
