import 'package:cv_thread/core/theme/app_theme.dart';
import 'package:cv_thread/domain/models/resume.dart';
import 'package:cv_thread/domain/repositories/resume_repository.dart';
import 'package:cv_thread/features/resumes_list/presentation/resumes_providers.dart';
import 'package:cv_thread/features/shell/create_launchpad_screen.dart';
import 'package:cv_thread/features/templates/widgets/template_selector_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('creation saves the selected template before opening details', (
      tester,
      ) async {
    final repository = _MemoryResumeRepository();
    Resume? openedResume;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          resumeRepositoryProvider.overrideWith((ref) async => repository),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: CreateLaunchpadScreen(
            onResumeCreated: (resume) => openedResume = resume,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('template-card-ats_clean')),
    );
    await tester.pumpAndSettle();
    expect(find.text('ATS / No-Photo'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('template-card-ats_clean')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('create_title_field')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.byKey(const ValueKey('create_title_field')),
      'Electrical Engineer',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('create_resume_button')),
    );
    await tester.tap(find.byKey(const ValueKey('create_resume_button')));
    await tester.pumpAndSettle();

    expect(openedResume?.title, 'Electrical Engineer');
    expect(openedResume?.templateId, 'ats_clean');
    expect(repository.createdTemplateId, 'ats_clean');
    expect(tester.takeException(), isNull);
  });

  testWidgets('persistent selector shows captions and changes the template', (
      tester,
      ) async {
    var selectedTemplateId = 'modern';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          bottomNavigationBar: StatefulBuilder(
            builder: (context, setState) => TemplateSelectorStrip(
              selectedTemplateId: selectedTemplateId,
              accentColor: Colors.teal,
              onSelected: (templateId) =>
                  setState(() => selectedTemplateId = templateId),
            ),
          ),
        ),
      ),
    );

    expect(find.text('2-Col · Photo'), findsWidgets);
    expect(find.text('Bold top bar, crisp layout'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('bottom_template_strip')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('template-strip-ats_clean')));
    await tester.pumpAndSettle();

    expect(selectedTemplateId, 'ats_clean');
    expect(find.text('1-Col · ATS / No-Photo'), findsWidgets);
    expect(find.text('Scanner-friendly single col'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _MemoryResumeRepository implements ResumeRepository {
  int _nextId = 1;
  final List<Resume> _resumes = [];
  String? createdTemplateId;

  @override
  Future<Resume> createWithDefaultSections(Resume resume) async {
    createdTemplateId = resume.templateId;
    final created = resume.copyWith(id: _nextId++);
    _resumes.add(created);
    return created;
  }

  @override
  Future<Resume> duplicate(
      int id, {
        required String title,
        required String timestamp,
      }) => throw UnimplementedError();

  @override
  Future<List<Resume>> getAll() async => List.of(_resumes);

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
  Future<int> insert(Resume resume) async {
    final created = resume.copyWith(id: _nextId++);
    _resumes.add(created);
    return created.id!;
  }

  @override
  Future<int> update(Resume resume) => throw UnimplementedError();

  @override
  Future<int> delete(int id) => throw UnimplementedError();
}
