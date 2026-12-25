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

  Future<List<BulletLibraryItem>> search({
    String? roleCategory,
    String? query,
  }) async {
    final clauses = <String>[];
    final arguments = <Object?>[];
    final category = roleCategory?.trim();
    final terms = RegExp(r'[a-z0-9]+')
        .allMatches(query?.toLowerCase() ?? '')
        .map((match) => match[0]!)
        .toList(growable: false);

    if (category != null && category.isNotEmpty) {
      clauses.add('role_category = ?');
      arguments.add(category);
    }
    for (final term in terms) {
      clauses.add('(LOWER(content) LIKE ? OR LOWER(skill_tag) LIKE ?)');
      final pattern = '%$term%';
      arguments
        ..add(pattern)
        ..add(pattern);
    }

    final rows = await _database.query(
      'bullet_library',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: arguments.isEmpty ? null : arguments,
      orderBy: 'role_category ASC, skill_tag ASC, id ASC',
    );
    final candidates = rows.map(BulletLibraryItem.fromMap);
    if (terms.isEmpty) {
      return candidates.toList(growable: false);
    }
    return candidates
        .where(
          (item) => terms.every(
            (term) =>
                _hasWordPrefix(item.content, term) ||
                _hasWordPrefix(item.skillTag, term),
          ),
        )
        .toList(growable: false);
  }

  bool _hasWordPrefix(String value, String prefix) {
    return RegExp(r'[a-z0-9]+')
        .allMatches(value.toLowerCase())
        .any((match) => match[0]!.startsWith(prefix));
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
