import 'package:sqflite/sqflite.dart';
import '../db/db_helper/helper.dart';
import '../db/db_model/device_status_model.dart';
import 'dart:developer';

class DeviceStatusRepository {
  static const String tableName = 'device_status';

  /// Insert / Update
  Future<void> insert(DeviceStatus status) async {
    final db = await AppDatabase.instance.database;
    await db.insert(
      tableName,
      status.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Fetch all (latest first)


  Future<List<DeviceStatus>> getAll() async {
    log("getAll() called", name: "DeviceStatusRepo");

    final db = await AppDatabase.instance.database;
    log("Database instance obtained", name: "DeviceStatusRepo");

    final result = await db.query(
      tableName,
      orderBy: 'received_at DESC',
    );

    final list = result.map((e) => DeviceStatus.fromMap(e)).toList();

    return list;
  }


  /// Fetch by phone number
  Future<DeviceStatus?> getLatestByPhone(String phoneNo) async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      tableName,
      where: 'phone_no = ?',
      whereArgs: [phoneNo],
      orderBy: 'received_at DESC',
      limit: 1,
    );

    if (result.isEmpty) return null;
    return DeviceStatus.fromMap(result.first);
  }

  /// Clear table
  Future<void> clear() async {
    final db = await AppDatabase.instance.database;
    await db.delete(tableName);
  }
}
