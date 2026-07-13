

import 'package:sqflite/sqflite.dart';

import '../db/db_helper/helper.dart';
import '../db/db_model/app_setting.dart';

class SettingsRepository {
  static const String tableName = 'app_settings';

  /// Save / Update setting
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

  /// Get value by key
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

  /// Get all settings
  Future<List<AppSetting>> getAll() async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(tableName);
    return result.map((e) => AppSetting.fromMap(e)).toList();
  }

  /// Delete by key
  Future<void> remove(String key) async {
    final db = await AppDatabase.instance.database;
    await db.delete(
      tableName,
      where: 'key = ?',
      whereArgs: [key],
    );
  }

  /// Clear all settings (logout/reset)
  Future<void> clear() async {
    final db = await AppDatabase.instance.database;
    await db.delete(tableName);
  }
}
