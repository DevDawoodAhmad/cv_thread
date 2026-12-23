import 'package:sqflite/sqflite.dart';

import '../../domain/models/section.dart';
import 'dao_utils.dart';

class SectionDao {
  const SectionDao(this._database);

  final DatabaseExecutor _database;

  Future<int> insert(Section section) {
    return _database.insert('sections', section.toMap());
  }

  Future<Section?> getById(int id) async {
    final rows = await _database.query(
      'sections',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Section.fromMap(rows.first);
  }

  Future<List<Section>> getByResumeId(int resumeId) async {
    final rows = await _database.query(
      'sections',
      where: 'resume_id = ?',
      whereArgs: [resumeId],
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(Section.fromMap).toList(growable: false);
  }

  Future<List<Section>> getAll() async {
    final rows = await _database.query(
      'sections',
      orderBy: 'resume_id ASC, sort_order ASC, id ASC',
    );
    return rows.map(Section.fromMap).toList(growable: false);
  }

  Future<int> update(Section section) {
    final id = requireId(section.id, 'section.id');
    final values = section.toMap()..remove('id');
    return _database.update(
      'sections',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) {
    return _database.delete('sections', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteByResumeId(int resumeId) {
    return _database.delete(
      'sections',
      where: 'resume_id = ?',
      whereArgs: [resumeId],
    );
  }
}
