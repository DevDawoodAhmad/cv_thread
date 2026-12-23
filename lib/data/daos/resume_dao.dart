import 'package:sqflite/sqflite.dart';

import '../../domain/models/resume.dart';
import 'dao_utils.dart';

class ResumeDao {
  const ResumeDao(this._database);

  final DatabaseExecutor _database;

  Future<int> insert(Resume resume) {
    return _database.insert('resumes', resume.toMap());
  }

  Future<Resume?> getById(int id) async {
    final rows = await _database.query(
      'resumes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Resume.fromMap(rows.first);
  }

  Future<List<Resume>> getAll() async {
    final rows = await _database.query(
      'resumes',
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(Resume.fromMap).toList(growable: false);
  }

  Future<int> update(Resume resume) {
    final id = requireId(resume.id, 'resume.id');
    final values = resume.toMap()..remove('id');
    return _database.update(
      'resumes',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) {
    return _database.delete('resumes', where: 'id = ?', whereArgs: [id]);
  }
}
