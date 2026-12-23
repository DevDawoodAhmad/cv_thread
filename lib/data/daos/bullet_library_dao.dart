import 'package:sqflite/sqflite.dart';

import '../../domain/models/bullet_library_item.dart';
import 'dao_utils.dart';

class BulletLibraryDao {
  const BulletLibraryDao(this._database);

  final DatabaseExecutor _database;

  Future<int> insert(BulletLibraryItem item) {
    return _database.insert('bullet_library', item.toMap());
  }

  Future<BulletLibraryItem?> getById(int id) async {
    final rows = await _database.query(
      'bullet_library',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : BulletLibraryItem.fromMap(rows.first);
  }

  Future<List<BulletLibraryItem>> getAll() async {
    final rows = await _database.query(
      'bullet_library',
      orderBy: 'role_category ASC, skill_tag ASC, id ASC',
    );
    return rows.map(BulletLibraryItem.fromMap).toList(growable: false);
  }

  Future<List<BulletLibraryItem>> getByRoleCategory(String roleCategory) async {
    final rows = await _database.query(
      'bullet_library',
      where: 'role_category = ?',
      whereArgs: [roleCategory],
      orderBy: 'skill_tag ASC, id ASC',
    );
    return rows.map(BulletLibraryItem.fromMap).toList(growable: false);
  }

  Future<List<BulletLibraryItem>> getBySkillTag(String skillTag) async {
    final rows = await _database.query(
      'bullet_library',
      where: 'skill_tag = ?',
      whereArgs: [skillTag],
      orderBy: 'role_category ASC, id ASC',
    );
    return rows.map(BulletLibraryItem.fromMap).toList(growable: false);
  }

  Future<int> update(BulletLibraryItem item) {
    final id = requireId(item.id, 'bulletLibraryItem.id');
    final values = item.toMap()..remove('id');
    return _database.update(
      'bullet_library',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) {
    return _database.delete('bullet_library', where: 'id = ?', whereArgs: [id]);
  }
}
