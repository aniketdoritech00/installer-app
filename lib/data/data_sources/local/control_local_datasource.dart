import 'package:di_cqur/core/errors/exceptions.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/data/models/command_log_model.dart';
import 'package:di_cqur/core/utils/app_utils.dart';

abstract class ControlLocalDataSource {
  Future<DeviceStatus?> getLatestStatus(String phoneNo);
  Future<int> updateLatestStatus({
    required String phoneNo,
    required String systemStatus,
  });
  Future<int> insertCommandLog(CommandLog log);
  Future<List<CommandLog>> getCommandLogs(String phoneNo);
}

class ControlLocalDataSourceImpl implements ControlLocalDataSource {
  static const String statusTable = 'device_status';
  static const String commandTable = 'command_logs';

  @override
  Future<DeviceStatus?> getLatestStatus(String phoneNo) async {
    try {
      final db = await AppDatabase.instance.database;
      final cleanPhone = AppUtils.cleanPhoneNumber(phoneNo);
      final rows = await db.query(statusTable, orderBy: 'received_at DESC');
      for (final row in rows) {
        final dbPhone = AppUtils.cleanPhoneNumber(row['phone_no']?.toString());
        if (dbPhone == cleanPhone) {
          return DeviceStatus.fromMap(row);
        }
      }
      return null;
    } catch (e) {
      throw AppDatabaseException('Failed to get latest device status: $e');
    }
  }

  @override
  Future<int> updateLatestStatus({
    required String phoneNo,
    required String systemStatus,
  }) async {
    try {
      final db = await AppDatabase.instance.database;
      final cleanPhone = AppUtils.cleanPhoneNumber(phoneNo);
      final rows = await db.query(statusTable, orderBy: 'received_at DESC');
      for (final row in rows) {
        final dbPhone = AppUtils.cleanPhoneNumber(row['phone_no']?.toString());
        if (dbPhone == cleanPhone) {
          final id = row['id'];
          return await db.update(
            statusTable,
            {
              'system_status': systemStatus,
              'received_at': DateTime.now().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [id],
          );
        }
      }
      return 0;
    } catch (e) {
      throw AppDatabaseException('Failed to update status: $e');
    }
  }

  @override
  Future<int> insertCommandLog(CommandLog log) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.insert(commandTable, log.toMap());
    } catch (e) {
      throw AppDatabaseException('Failed to log command: $e');
    }
  }

  @override
  Future<List<CommandLog>> getCommandLogs(String phoneNo) async {
    try {
      final db = await AppDatabase.instance.database;
      final cleanPhone = AppUtils.cleanPhoneNumber(phoneNo);
      final result = await db.query(commandTable, orderBy: 'sent_at DESC');
      if (cleanPhone.isEmpty) {
        return result.map((e) => CommandLog.fromMap(e)).toList();
      }
      return result
          .where((row) =>
              AppUtils.cleanPhoneNumber(row['phone_no']?.toString()) ==
              cleanPhone)
          .map((e) => CommandLog.fromMap(e))
          .toList();
    } catch (e) {
      throw AppDatabaseException('Failed to fetch command logs: $e');
    }
  }
}
