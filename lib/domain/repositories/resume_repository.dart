import '../models/resume.dart';

abstract interface class ResumeRepository {
  Future<int> insert(Resume resume);

  Future<Resume> createWithDefaultSections(Resume resume);

  Future<Resume?> getById(int id);

  Future<List<Resume>> getAll();

  Future<int> update(Resume resume);

  Future<int> delete(int id);

  Future<Resume> duplicate(
    int id, {
    required String title,
    required String timestamp,
  });
}
