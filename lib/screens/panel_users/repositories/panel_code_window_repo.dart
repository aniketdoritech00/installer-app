import 'package:sqflite/sqflite.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/panel_code_window_map_model.dart';

class PanelCodeWindowRepository {
  PanelCodeWindowRepository();

  Future<int> upsertWindow(PanelCodeWindowMap window) async {
    final db = await AppDatabase.instance.database;
    return await db.insert(
      'panel_code_window_map',
      window.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<PanelCodeWindowMap?> getWindowByCode(
      String simNumber,
      int getCode,
      ) async {
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'panel_code_window_map',
      where: 'panel_sim_number = ? AND get_code = ?',
      whereArgs: [simNumber, getCode],
    );
    if (maps.isEmpty) return null;
    return PanelCodeWindowMap.fromMap(maps.first);
  }

  Future<List<PanelCodeWindowMap>> getAllWindows(String simNumber) async {
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'panel_code_window_map',
      where: 'panel_sim_number = ?',
      whereArgs: [simNumber],
      orderBy: 'get_code ASC',
    );
    return maps.map((e) => PanelCodeWindowMap.fromMap(e)).toList();
  }
}
