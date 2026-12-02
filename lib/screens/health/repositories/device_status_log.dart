import 'package:flutter/foundation.dart';
import 'package:di_cqur/core/utils/app_utils.dart';
import 'package:sqflite/sqflite.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'dart:developer';

class DeviceStatusRepository {
  static const String tableName = 'device_status';

  Future<void> insert(
    DeviceStatus status, {
    bool preserveExistingOnEmpty = true,
  }) async {
    final db = await AppDatabase.instance.database;
    var statusToSave = status;

    if (preserveExistingOnEmpty) {
      final existing = await getLatestByPhone(status.phoneNo);
      if (existing != null) {
        String keepReported(String incoming, String previous) =>
            _isMissingStatusValue(incoming) ? previous : incoming;

        statusToSave = status.copyWith(
          mainsPower: keepReported(status.mainsPower, existing.mainsPower),
          solarPower: keepReported(status.solarPower, existing.solarPower),
          battery: keepReported(status.battery, existing.battery),
          signal: keepReported(status.signal, existing.signal),
          systemStatus: keepReported(status.systemStatus, existing.systemStatus),
          silenceStatus: keepReported(status.silenceStatus, existing.silenceStatus),
          hooterStatus: keepReported(status.hooterStatus, existing.hooterStatus),
          fireSystem: keepReported(status.fireSystem, existing.fireSystem),
          wiredZone: keepReported(status.wiredZone, existing.wiredZone),
          rfZone: keepReported(status.rfZone, existing.rfZone),
          wiredStatus: keepReported(status.wiredStatus, existing.wiredStatus),
          rfStatus: keepReported(status.rfStatus, existing.rfStatus),
          wiredAlarm: keepReported(status.wiredAlarm, existing.wiredAlarm),
          rfAlarm: keepReported(status.rfAlarm, existing.rfAlarm),
          extAlarm: keepReported(status.extAlarm, existing.extAlarm),
        );
      }
    }

    await db.insert(
      tableName,
      statusToSave.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateLatestStatus({
    required String phoneNo,
    required String systemStatus,
    String? wiredStatus,
    String? rfStatus,
  }) async {
    final db = await AppDatabase.instance.database;

    final searchPhone = AppUtils.cleanPhoneNumber(phoneNo);

    if (searchPhone.isEmpty) {
      debugPrint('[DeviceStatusRepo] Invalid phone: $phoneNo');
      return 0;
    }

    final rows = await db.query(tableName, orderBy: 'id DESC');

    for (final row in rows) {
      final dbPhone = AppUtils.cleanPhoneNumber(row['phone_no']?.toString());

      if (dbPhone != searchPhone) {
        continue;
      }

      final id = row['id'];

      final now = DateTime.now().toIso8601String();

      final upperStatus = systemStatus.toUpperCase();
      final values = <String, Object?>{
        'system_status': systemStatus,
        'received_at': now,
      };
      if (wiredStatus != null) {
        values['wired_status'] = wiredStatus;
      } else if (upperStatus.contains('WIRED')) {
        values['wired_status'] = systemStatus;
      }
      if (rfStatus != null) {
        values['rf_status'] = rfStatus;
      } else if (upperStatus.contains('RF')) {
        values['rf_status'] = systemStatus;
      }

      final count = await db.update(
        tableName,
        values,
        where: 'id = ?',
        whereArgs: [id],
      );

      debugPrint(
        '[DeviceStatusRepo] Latest row updated '
        'id=$id | '
        'phone=$searchPhone | '
        'status=$systemStatus | '
        'time=$now',
      );

      return count;
    }

    debugPrint(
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
      wiredStatus:
          wiredStatus ?? (systemStatus.contains('WIRED') ? systemStatus : ''),
      rfStatus: rfStatus ?? (systemStatus.contains('RF') ? systemStatus : ''),
      wiredAlarm: '',
      rfAlarm: '',
      extAlarm: '',
      receivedAt: now,
    );
    await insert(newStatus);
    return 1;
  }

  Future<List<DeviceStatus>> getAll() async {
    log("getAll() called", name: "DeviceStatusRepo");

    final db = await AppDatabase.instance.database;
    log("Database instance obtained", name: "DeviceStatusRepo");

    // Alarm processing previously changed received_at on every historical
    // row. Use insertion order to identify the newest row and recover any
    // blank health fields from earlier reports for that same panel.
    final rows = await db.query(tableName, orderBy: 'id DESC');
    final rowsByPhone = <String, List<Map<String, Object?>>>{};
    for (final row in rows) {
      final phone = AppUtils.cleanPhoneNumber(row['phone_no']?.toString());
      if (phone.isEmpty) continue;
      rowsByPhone.putIfAbsent(phone, () => []).add(row);
    }

    return rowsByPhone.values.map(_mergeStatusHistory).toList();
  }

  Future<DeviceStatus?> getLatestByPhone(String phoneNo) async {
    final db = await AppDatabase.instance.database;
    final searchPhone = AppUtils.cleanPhoneNumber(phoneNo);

    if (searchPhone.isEmpty) {
      debugPrint('[DeviceStatusRepo] Invalid phone: $phoneNo');
      return null;
    }

    final rows = await db.query(tableName, orderBy: 'id DESC');
    final matchingRows = rows
        .where(
          (row) =>
              AppUtils.cleanPhoneNumber(row['phone_no']?.toString()) ==
              searchPhone,
        )
        .toList();

    if (matchingRows.isEmpty) {
      debugPrint('[DeviceStatusRepo] No status found for $searchPhone');
      return null;
    }

    final device = _mergeStatusHistory(matchingRows);

    debugPrint(
      '[DeviceStatusRepo] Latest status found: '
      'phone=${device.phoneNo} | '
      'status=${device.systemStatus} | '
      'receivedAt=${device.receivedAt}',
    );

    return device;
  }

  bool _isMissingStatusValue(String value) {
    final normalized = value.trim().toUpperCase();
    return normalized.isEmpty ||
        normalized == 'NA' ||
        normalized == 'N/A' ||
        normalized == 'NOT RECEIVED';
  }

  DeviceStatus _mergeStatusHistory(List<Map<String, Object?>> rows) {
    final latest = DeviceStatus.fromMap(rows.first);
    String recover(
      String current,
      String Function(DeviceStatus status) readField,
    ) {
      if (!_isMissingStatusValue(current)) return current;
      for (final row in rows.skip(1)) {
        final value = readField(DeviceStatus.fromMap(row));
        if (!_isMissingStatusValue(value)) return value;
      }
      return current;
    }

    return latest.copyWith(
      mainsPower: recover(latest.mainsPower, (status) => status.mainsPower),
      solarPower: recover(latest.solarPower, (status) => status.solarPower),
      battery: recover(latest.battery, (status) => status.battery),
      signal: recover(latest.signal, (status) => status.signal),
      silenceStatus: recover(
        latest.silenceStatus,
        (status) => status.silenceStatus,
      ),
      hooterStatus: recover(latest.hooterStatus, (status) => status.hooterStatus),
      fireSystem: recover(latest.fireSystem, (status) => status.fireSystem),
      wiredZone: recover(latest.wiredZone, (status) => status.wiredZone),
      rfZone: recover(latest.rfZone, (status) => status.rfZone),
      systemStatus: recover(latest.systemStatus, (status) => status.systemStatus),
      receivedAt: recover(latest.receivedAt, (status) => status.receivedAt),
    );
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

  Future<void> clear() async {
    final db = await AppDatabase.instance.database;
    await db.delete(tableName);
  }
}
