import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/cv_typography.dart';
import '../../../data/local/app_database.dart';
import '../../../data/repositories/sqlite_resume_repository.dart';
import '../../../domain/models/resume.dart';
import '../../../domain/repositories/resume_import_repository.dart';
import '../../../domain/repositories/resume_repository.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});

final resumeRepositoryProvider = FutureProvider<ResumeRepository>((ref) async {
  final database = await ref.watch(appDatabaseProvider).database;
  return SqliteResumeRepository(database);
});

final resumeImportRepositoryProvider = FutureProvider<ResumeImportRepository>((
    ref,
    ) async {
  final database = await ref.watch(appDatabaseProvider).database;
  return SqliteResumeRepository(database);
});

final resumesListProvider =
AsyncNotifierProvider<ResumesListNotifier, List<Resume>>(
  ResumesListNotifier.new,
);

class ResumesListNotifier extends AsyncNotifier<List<Resume>> {
  @override
  Future<List<Resume>> build() async {
    final repository = await ref.watch(resumeRepositoryProvider.future);
    return repository.getAll();
  }

  Future<void> createResume(
      String title, {
        String templateId = 'modern',
      }) async {
    await createResumeAndReturn(title, templateId: templateId);
  }

  Future<Resume?> createResumeAndReturn(
      String title, {
        String templateId = 'modern',
        String? accentColor,
      }) async {
    final trimmedTitle = _requireTitle(title);
    final timestamp = _now();
    Resume? created;
    _showLoadingIfNoData();
    state = await AsyncValue.guard(() async {
      final repository = await ref.read(resumeRepositoryProvider.future);
      created = await repository.createWithDefaultSections(
        _newResume(
          trimmedTitle,
          timestamp,
          templateId,
        ).copyWith(accentColor: accentColor),
      );
      return repository.getAll();
    });
    return state.hasError ? null : created;
  }

  Future<void> renameResume(int resumeId, String title) {
    final trimmedTitle = _requireTitle(title);
    return _mutate((repository) async {
      final resume = await repository.getById(resumeId);
      if (resume == null) {
        throw StateError('Resume $resumeId does not exist.');
      }
      await repository.update(
        resume.copyWith(title: trimmedTitle, updatedAt: _now()),
      );
    });
  }

  Future<void> duplicateResume(int resumeId) {
    return _mutate((repository) async {
      final resume = await repository.getById(resumeId);
      if (resume == null) {
        throw StateError('Resume $resumeId does not exist.');
      }
      await repository.duplicate(
        resumeId,
        title: '${resume.title} copy',
        timestamp: _now(),
      );
    });
  }

  Future<void> deleteResume(int resumeId) {
    return _mutate((repository) async {
      await repository.delete(resumeId);
    });
  }

  Future<void> reload() async {
    _showLoadingIfNoData();
    state = await AsyncValue.guard(() async {
      final repository = await ref.read(resumeRepositoryProvider.future);
      return repository.getAll();
    });
  }

  Future<void> _mutate(
      Future<void> Function(ResumeRepository repository) action,
      ) async {
    _showLoadingIfNoData();
    state = await AsyncValue.guard(() async {
      final repository = await ref.read(resumeRepositoryProvider.future);
      await action(repository);
      return repository.getAll();
    });
  }

  void _showLoadingIfNoData() {
    if (state.hasError || !state.hasValue) {
      state = const AsyncLoading();
    }
  }

  String _requireTitle(String title) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Title must not be empty.');
    }
    return trimmed;
  }

  String _now() => DateTime.now().toUtc().toIso8601String();

  Resume _newResume(String title, String timestamp, String templateId) {
    return Resume(
      title: title,
      templateId: templateId,
      accentColor: '#0E9488',
      headingFont: CvTypography.defaultHeadingFamily,
      bodyFont: CvTypography.defaultBodyFamily,
      updatedAt: timestamp,
      createdAt: timestamp,
    );
  }
}
