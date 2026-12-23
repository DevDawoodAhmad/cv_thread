import 'package:sqflite/sqflite.dart';

import '../../domain/models/entry.dart';
import 'dao_utils.dart';

class EntryDao {
  const EntryDao(this._database);

  final DatabaseExecutor _database;

  Future<int> insert(Entry entry) {
    return _database.insert('entries', entry.toMap());
  }

  Future<Entry?> getById(int id) async {
    final rows = await _database.query(
      'entries',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Entry.fromMap(rows.first);
  }

  Future<List<Entry>> getBySectionId(int sectionId) async {
    final rows = await _database.query(
      'entries',
      where: 'section_id = ?',
      whereArgs: [sectionId],
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(Entry.fromMap).toList(growable: false);
  }

  Future<List<Entry>> getAll() async {
    final rows = await _database.query(
      'entries',
      orderBy: 'section_id ASC, sort_order ASC, id ASC',
    );
    return rows.map(Entry.fromMap).toList(growable: false);
  }

  Future<int> update(Entry entry) {
    final id = requireId(entry.id, 'entry.id');
    final values = entry.toMap()..remove('id');
    return _database.update(
      'entries',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) {
    return _database.delete('entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteBySectionId(int sectionId) {
    return _database.delete(
      'entries',
      where: 'section_id = ?',
      whereArgs: [sectionId],
    );
  }
}
