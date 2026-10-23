import 'package:sqflite/sqflite.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/app_setting.dart';

class SettingsRepository {
  static const String tableName = 'app_settings';

  Future<void> set(String key, String value) async {
    final db = await AppDatabase.instance.database;

    await db.insert(
      tableName,
      {
        'key': key,
        'value': value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> get(String key) async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      tableName,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return result.first['value'] as String;
  }

  Future<List<AppSetting>> getAll() async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(tableName);
    return result.map((e) => AppSetting.fromMap(e)).toList();
  }

  Future<void> remove(String key) async {
    final db = await AppDatabase.instance.database;
    await db.delete(
      tableName,
      where: 'key = ?',
      whereArgs: [key],
    );
  }

  Future<void> clear() async {
    final db = await AppDatabase.instance.database;
    await db.delete(tableName);
  }
}
