import 'package:sqflite/sqflite.dart';

import '../../domain/models/bullet.dart';
import 'dao_utils.dart';

class BulletDao {
  const BulletDao(this._database);

  final DatabaseExecutor _database;

  Future<int> insert(Bullet bullet) {
    return _database.insert('bullets', bullet.toMap());
  }

  Future<Bullet?> getById(int id) async {
    final rows = await _database.query(
      'bullets',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Bullet.fromMap(rows.first);
  }

  Future<List<Bullet>> getByEntryId(int entryId) async {
    final rows = await _database.query(
      'bullets',
      where: 'entry_id = ?',
      whereArgs: [entryId],
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(Bullet.fromMap).toList(growable: false);
  }

  Future<List<Bullet>> getAll() async {
    final rows = await _database.query(
      'bullets',
      orderBy: 'entry_id ASC, sort_order ASC, id ASC',
    );
    return rows.map(Bullet.fromMap).toList(growable: false);
  }

  Future<int> update(Bullet bullet) {
    final id = requireId(bullet.id, 'bullet.id');
    final values = bullet.toMap()..remove('id');
    return _database.update(
      'bullets',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) {
    return _database.delete('bullets', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteByEntryId(int entryId) {
    return _database.delete(
      'bullets',
      where: 'entry_id = ?',
      whereArgs: [entryId],
    );
  }
}
