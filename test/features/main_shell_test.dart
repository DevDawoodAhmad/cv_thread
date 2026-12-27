import 'package:cv_thread/core/theme/app_theme.dart';
import 'package:cv_thread/domain/models/resume.dart';
import 'package:cv_thread/domain/repositories/resume_repository.dart';
import 'package:cv_thread/features/resumes_list/presentation/resumes_providers.dart';
import 'package:cv_thread/features/shell/main_shell_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shell tabs switch and Create state is retained', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          resumeRepositoryProvider.overrideWith(
                (ref) async => _EmptyResumeRepository(),
          ),
        ],
        child: MaterialApp(theme: AppTheme.dark, home: const MainShellScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Good evening'), findsOneWidget);
    await tester.tap(_navigationDestination('Create'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('create_title_field')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('create_title_field')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('create_title_field')),
      'Design Lead',
    );
    await tester.tap(_navigationDestination('Tools'));
    await tester.pumpAndSettle();
    expect(find.text('Smart Tools'), findsOneWidget);

    await tester.tap(_navigationDestination('Create'));
    await tester.pumpAndSettle();
    final titleField = tester.widget<TextField>(
      find.byKey(const ValueKey('create_title_field')),
    );
    expect(titleField.controller?.text, 'Design Lead');

    await tester.tap(_navigationDestination('Settings'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('profile_settings_list')),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(find.text('Local-only mode (offline)'), findsOneWidget);
    expect(find.text('Log out'), findsNothing);
  });
}

Finder _navigationDestination(String label) {
  return find.descendant(
    of: find.byKey(const ValueKey('main_navigation')),
    matching: find.text(label),
  );
}

class _EmptyResumeRepository implements ResumeRepository {
  @override
  Future<List<Resume>> getAll() async => [];

  @override
  Future<Resume?> getById(int id) async => null;

  @override
  Future<int> insert(Resume resume) async {
    throw UnimplementedError();
  }

  @override
  Future<Resume> createWithDefaultSections(Resume resume) async {
    throw UnimplementedError();
  }

  @override
  Future<int> update(Resume resume) async {
    throw UnimplementedError();
  }

  @override
  Future<int> delete(int id) async {
    throw UnimplementedError();
  }

  @override
  Future<Resume> duplicate(
      int id, {
        required String title,
        required String timestamp,
      }) async {
    throw UnimplementedError();
  }
}
