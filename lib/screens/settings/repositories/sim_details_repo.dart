import 'package:di_cqur/screens/settings/cubits/sim_detail_cubit.dart';
import 'package:di_cqur/data/models/sim_info_model.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:sqflite/sqflite.dart';
import 'package:di_cqur/data/models/sim_detail_model.dart';

class SimDetailRepository {
  static const String table = 'sim_detail';

  SimDetailRepository();

  Future<int> insert(SimDetailModel model) async {
    final db = await AppDatabase.instance.database;
    return await db.insert(
      table,
      model.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<SimDetailModel?> getSim() async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(table, limit: 1);

    if (result.isEmpty) return null;

    return SimDetailModel.fromMap(result.first);
  }

  Future<SimDetailModel?> getByUser(int userId) async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      table,
      limit: 1,
    );

    if (result.isEmpty) return null;

    return SimDetailModel.fromMap(result.first);
  }

  Future<SimDetailModel?> getByUserAndSlot(int userId, int slot) async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      table,
      where: 'user_id = ? AND slot = ?',
      whereArgs: [userId, slot],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return SimDetailModel.fromMap(result.first);
  }

  Future<List<SimDetailModel>> getListByUser(int userId) async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      table,
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    return result.map(SimDetailModel.fromMap).toList();
  }

  Future<List<SimDetailModel>> getAll() async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(table);
    return result.map(SimDetailModel.fromMap).toList();
  }

  Future<SimDetailModel?> getById() async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      table,
      limit: 1,
    );
    return result.isNotEmpty ? SimDetailModel.fromMap(result.first) : null;
  }

  Future<int> update(SimDetailModel model) async {
    final db = await AppDatabase.instance.database;
    return await db.update(
      table,
      model.toMap(),
      where: 'id = ?',
      whereArgs: [model.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await AppDatabase.instance.database;
    return await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteByUser(int userId) async {
    final db = await AppDatabase.instance.database;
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
