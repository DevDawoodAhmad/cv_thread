import 'package:sqflite/sqflite.dart';

class AppPreferencesDao {
  const AppPreferencesDao(this._database);

  final Database _database;

  Future<bool> getBool(String key, {bool defaultValue = false}) async {
    final rows = await _database.query(
      'app_preferences',
      columns: ['preference_value'],
      where: 'preference_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return defaultValue;
    }
    return switch (rows.single['preference_value']) {
      'true' => true,
      'false' => false,
      final value => throw FormatException(
        'Preference "$key" has an invalid boolean value: $value.',
      ),
    };
  }

  Future<void> setBool(String key, bool value) async {
    await _database.insert('app_preferences', {
      'preference_key': key,
      'preference_value': value ? 'true' : 'false',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getString(String key) async {
    final rows = await _database.query(
      'app_preferences',
      columns: ['preference_value'],
      where: 'preference_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single['preference_value'] as String?;
  }

  Future<void> setString(String key, String value) async {
    await _database.insert('app_preferences', {
      'preference_key': key,
      'preference_value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
