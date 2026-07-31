import 'package:di_cqur/cubits/sim_detail/sim_detail_cubit.dart';
import 'package:di_cqur/db/db_helper/load_db.dart';
import 'package:di_cqur/model/sim_info_model.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:sqflite/sqflite.dart';

import '../db/db_model/sim_detail_model.dart';

class SimDetailRepository {
  static const String table = 'sim_detail';

  SimDetailRepository();

  /// CREATE
  Future<int> insert(SimDetailModel model) async {
    final db = await LoadDB.database;
    return await db.insert(
      table,
      model.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<SimDetailModel?> getSim() async {
    final db = await LoadDB.database;
    final result = await db.query(table, limit: 1);

    if (result.isEmpty) return null;

    return SimDetailModel.fromMap(result.first);
  }

  Future<SimDetailModel?> getByUser(int userId) async {
    final db = await LoadDB.database;
    final result = await db.query(
      table,
      // where: 'user_id = ?',
      // whereArgs: [userId],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return SimDetailModel.fromMap(result.first);
  }

  Future<SimDetailModel?> getByUserAndSlot(int userId, int slot) async {
    final db = await LoadDB.database;
    final result = await db.query(
      table,
      where: 'user_id = ? AND slot = ?',
      whereArgs: [userId, slot],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return SimDetailModel.fromMap(result.first);
  }

  /// READ by user
  Future<List<SimDetailModel>> getListByUser(int userId) async {
    final db = await LoadDB.database;
    final result = await db.query(
      table,
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    return result.map(SimDetailModel.fromMap).toList();
  }

  /// READ all
  Future<List<SimDetailModel>> getAll() async {
    final db = await LoadDB.database;
    final result = await db.query(table);
    return result.map(SimDetailModel.fromMap).toList();
  }

  /// READ by id
  /// int id
  Future<SimDetailModel?> getById() async {
    final db = await LoadDB.database;
    final result = await db.query(
      table,
      // where: 'id = ?',
      //whereArgs: [id],
      limit: 1,
    );
    return result.isNotEmpty ? SimDetailModel.fromMap(result.first) : null;
  }

  /// UPDATE
  Future<int> update(SimDetailModel model) async {
    final db = await LoadDB.database;
    return await db.update(
      table,
      model.toMap(),
      where: 'id = ?',
      whereArgs: [model.id],
    );
  }

  /// DELETE single
  Future<int> delete(int id) async {
    final db = await LoadDB.database;
    return await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  /// DELETE by user
  Future<int> deleteByUser(int userId) async {
    final db = await LoadDB.database;
    return await db.delete(table, where: 'user_id = ?', whereArgs: [userId]);
  }

  Future<void> confirmSim(BuildContext context, SimInfoModel sim) async {
    AppPreferences.setSelectedSim(sim.subId);
    final model = SimDetailModel(
      userId: 1,
      carrier: sim.carrierName,
      subscriptionId: sim.subId,
      number: sim.phoneNumber,
      slot: sim.slotIndex,
    );
    await context.read<SimDetailCubit>().addSim(model);
  }
}
