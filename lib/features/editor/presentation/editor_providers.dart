import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/daos/bullet_library_dao.dart';
import '../../../data/repositories/sqlite_bullet_library_repository.dart';
import '../../../data/repositories/sqlite_resume_editor_repository.dart';
import '../../../domain/models/bullet.dart';
import '../../../domain/models/entry.dart';
import '../../../domain/models/personal_details.dart';
import '../../../domain/models/resume.dart';
import '../../../domain/models/resume_editor_data.dart';
import '../../../domain/models/resume_layout.dart';
import '../../../domain/models/section.dart';
import '../../../domain/repositories/bullet_library_repository.dart';
import '../../../domain/repositories/resume_editor_repository.dart';
import '../../resumes_list/presentation/resumes_providers.dart';

final resumeEditorRepositoryProvider = FutureProvider<ResumeEditorRepository>((
    ref,
    ) async {
  final database = await ref.watch(appDatabaseProvider).database;
  return SqliteResumeEditorRepository(database);
});

final bulletLibraryRepositoryProvider = FutureProvider<BulletLibraryRepository>(
      (ref) async {
    final database = await ref.watch(appDatabaseProvider).database;
    return SqliteBulletLibraryRepository(BulletLibraryDao(database));
  },
);

final resumeEditorProvider =
AsyncNotifierProvider.family<ResumeEditorNotifier, ResumeEditorData, int>(
  ResumeEditorNotifier.new,
);

class ResumeEditorNotifier extends AsyncNotifier<ResumeEditorData> {
  ResumeEditorNotifier(this.resumeId);

  final int resumeId;

  @override
  Future<ResumeEditorData> build() async {
    final repository = await ref.watch(resumeEditorRepositoryProvider.future);
    return repository.load(resumeId);
  }

  Future<Entry> addEntry({
    required int sectionId,
    required String title,
    String? subtitle,
    String? location,
    String? startDate,
    String? endDate,
    bool isCurrent = false,
  }) async {
    final data = _currentData();
    final section = data.sections.firstWhere(
          (candidate) => candidate.section.id == sectionId,
      orElse: () => throw StateError('Section $sectionId does not exist.'),
    );
    return _mutate(
          (repository) => repository.addEntry(
        Entry(
          sectionId: sectionId,
          title: title,
          subtitle: subtitle,
          location: location,
          startDate: startDate,
          endDate: endDate,
          isCurrent: isCurrent,
          sortOrder: section.entries.length,
        ),
      ),
    );
  }

  Future<Entry> updateEntry(Entry entry) {
    return _mutate((repository) => repository.updateEntry(entry));
  }

  Future<void> deleteEntry(int entryId) {
    return _mutate((repository) => repository.deleteEntry(entryId));
  }

  Future<Bullet> addBullet(int entryId, String content) async {
    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty) {
      throw ArgumentError.value(
        content,
        'content',
        'Bullet must not be empty.',
      );
    }
    final data = _currentData();
    final entry = _findEntry(data, entryId);
    return _mutate(
          (repository) => repository.addBullet(
        Bullet(
          entryId: entryId,
          content: trimmedContent,
          sortOrder: entry.bullets.length,
        ),
      ),
    );
  }

  Future<Bullet> updateBullet(Bullet bullet) {
    if (bullet.content.trim().isEmpty) {
      throw ArgumentError.value(
        bullet.content,
        'bullet.content',
        'Bullet must not be empty.',
      );
    }
    return _mutate((repository) => repository.updateBullet(bullet));
  }

  Future<void> deleteBullet(int bulletId) {
    return _mutate((repository) => repository.deleteBullet(bulletId));
  }

  Future<void> savePersonalDetails(PersonalDetails details) {
    return _mutate(
          (repository) => repository.savePersonalDetails(resumeId, details),
    );
  }

  Future<void> updateResumeStyle({
    String? templateId,
    String? accentColor,
    String? headingFont,
    String? bodyFont,
    ResumeLayout? layout,
  }) async {
    final current = _currentData().resume;
    final updated = current.copyWith(
      templateId: templateId,
      accentColor: accentColor,
      headingFont: headingFont,
      bodyFont: bodyFont,
      layout: layout,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    if (_styleEquals(current, updated)) {
      return;
    }
    await _mutate<Resume>((repository) => repository.updateResume(updated));
    ref.invalidate(resumesListProvider);
  }

  Future<void> reorderSections(List<int> sectionIds) {
    return _mutate(
          (repository) => repository.reorderSections(resumeId, sectionIds),
    );
  }

  Future<Section> addSection(String title) {
    return _mutate((repository) => repository.addSection(resumeId, title));
  }

  Future<Section> renameSection(int sectionId, String title) {
    return _mutate((repository) => repository.renameSection(sectionId, title));
  }

  Future<void> deleteSection(int sectionId) {
    return _mutate((repository) => repository.deleteSection(sectionId));
  }

  Future<void> reload() async {
    if (state.hasError || !state.hasValue) {
      state = const AsyncLoading();
    }
    state = await AsyncValue.guard(() async {
      final repository = await ref.read(resumeEditorRepositoryProvider.future);
      return repository.load(resumeId);
    });
  }

  Future<T> _mutate<T>(
      Future<T> Function(ResumeEditorRepository repository) action,
      ) async {
    try {
      final repository = await ref.read(resumeEditorRepositoryProvider.future);
      final result = await action(repository);
      state = AsyncData(await repository.load(resumeId));
      return result;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  ResumeEditorData _currentData() {
    final data = state.asData?.value;
    if (data == null) {
      throw StateError('Resume editor data is not loaded.');
    }
    return data;
  }

  ResumeEditorEntry _findEntry(ResumeEditorData data, int entryId) {
    for (final section in data.sections) {
      for (final entry in section.entries) {
        if (entry.entry.id == entryId) {
          return entry;
        }
      }
    }
    throw StateError('Entry $entryId does not exist in this resume.');
  }

  bool _styleEquals(Resume first, Resume second) {
    return first.templateId == second.templateId &&
        first.accentColor == second.accentColor &&
        first.headingFont == second.headingFont &&
        first.bodyFont == second.bodyFont &&
        first.layout.encode() == second.layout.encode();
  }
}
