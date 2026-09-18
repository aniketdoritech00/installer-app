import 'package:di_cqur/utils/app_utils.dart';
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

  Future<int> updateLatestStatus({
    required String phoneNo,
    required String systemStatus,
  }) async {
    final db = await AppDatabase.instance.database;

    final searchPhone = AppUtils.cleanPhoneNumber(phoneNo);

    if (searchPhone.isEmpty) {
      print('[DeviceStatusRepo] Invalid phone: $phoneNo');
      return 0;
    }

    final rows = await db.query(tableName, orderBy: 'received_at DESC');

    for (final row in rows) {
      final dbPhone = AppUtils.cleanPhoneNumber(row['phone_no']?.toString());

      if (dbPhone != searchPhone) {
        continue;
      }

      final id = row['id'];

      final now = DateTime.now().toIso8601String();

      final count = await db.update(
        tableName,
        {
          'system_status': systemStatus,
          'wired_status': systemStatus.contains('WIRED') ? systemStatus : '',
          'rf_status': systemStatus.contains('RF') ? systemStatus : '',
          'received_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      print(
        '[DeviceStatusRepo] Latest row updated '
        'id=$id | '
        'phone=$searchPhone | '
        'status=$systemStatus | '
        'time=$now',
      );

      return count;
    }

    print(
      '[DeviceStatusRepo] No record found for $searchPhone, inserting new record',
    );
    final now = DateTime.now().toIso8601String();
    final newStatus = DeviceStatus(
      phoneNo: phoneNo,
      mainsPower: "NA",
      solarPower: "NA",
      battery: "NA",
      signal: "NA",
      systemStatus: systemStatus,
      wiredStatus: systemStatus.contains('WIRED') ? systemStatus : '',
      rfStatus: systemStatus.contains('RF') ? systemStatus : '',
      wiredAlarm: '',
      rfAlarm: '',
      extAlarm: '',
      receivedAt: now,
    );
    await insert(newStatus);
    return 1;
  }

  /// Fetch all (latest first)

  Future<List<DeviceStatus>> getAll() async {
    log("getAll() called", name: "DeviceStatusRepo");

    final db = await AppDatabase.instance.database;
    log("Database instance obtained", name: "DeviceStatusRepo");

    final result = await db.query(tableName, orderBy: 'received_at DESC');

    final list = result.map((e) => DeviceStatus.fromMap(e)).toList();

    return list;
  }

  /// Fetch by phone number
  Future<DeviceStatus?> getLatestByPhone(String phoneNo) async {
    final db = await AppDatabase.instance.database;

    final searchPhone = AppUtils.cleanPhoneNumber(phoneNo);

    if (searchPhone.isEmpty) {
      print('[DeviceStatusRepo] Invalid phone: $phoneNo');
      return null;
    }

    final result = await db.query(
      tableName,
      where: 'phone_no LIKE ?',
      whereArgs: ['%$searchPhone'],
      orderBy: 'received_at DESC',
      limit: 1,
    );

    if (result.isEmpty) {
      print('[DeviceStatusRepo] No status found for $searchPhone');
      return null;
    }

    final device = DeviceStatus.fromMap(result.first);

    print(
      '[DeviceStatusRepo] Latest status found: '
      'phone=${device.phoneNo} | '
      'status=${device.systemStatus} | '
      'receivedAt=${device.receivedAt}',
    );

    return device;
  }

  Future<int> updateSystemStatus({
    required String phoneNo,
    required String status,
  }) async {
    final db = await AppDatabase.instance.database;

    final searchPhone = AppUtils.cleanPhoneNumber(phoneNo);

    if (searchPhone.isEmpty) {
      return 0;
    }

    final result = await db.query(tableName, orderBy: 'received_at DESC');

    for (final row in result) {
      final dbPhone = AppUtils.cleanPhoneNumber(row['phone_no']?.toString());

      if (dbPhone == searchPhone) {
        final id = row['id'];

        return db.update(
          tableName,
          {'system_status': status},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }

    return 0;
  }

  /// Clear table
  Future<void> clear() async {
    final db = await AppDatabase.instance.database;
    await db.delete(tableName);
  }
}
