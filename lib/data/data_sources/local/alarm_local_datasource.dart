import 'package:di_cqur/core/errors/exceptions.dart';
import 'db/db_helper/helper.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:sqflite/sqflite.dart';

abstract class AlarmLocalDataSource {
  Future<List<DigitalAlertModel>> getAllAlerts();
  Future<List<DigitalAlertModel>> getAlertsByPhone(String phone);
  Future<int> insertAlert(DigitalAlertModel alert);
  Future<int> acknowledgeAlert(int id);
  Future<int> acknowledgeAllAlerts();
  Future<int> getUnacknowledgedCount();
}

class AlarmLocalDataSourceImpl implements AlarmLocalDataSource {
  static const String tableName = 'alerts';

  @override
  Future<List<DigitalAlertModel>> getAllAlerts() async {
    try {
      final db = await AppDatabase.instance.database;
      final result = await db.query(tableName, orderBy: 'dateTime DESC');
      return result.map((e) => DigitalAlertModel.fromMap(e)).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to fetch alerts: $e');
    }
  }

  @override
  Future<List<DigitalAlertModel>> getAlertsByPhone(String phone) async {
    try {
      final db = await AppDatabase.instance.database;
      final result = await db.query(
        tableName,
        where: 'phoneNumber LIKE ?',
        whereArgs: ['%$phone%'],
        orderBy: 'dateTime DESC',
      );
      return result.map((e) => DigitalAlertModel.fromMap(e)).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to fetch alerts by phone: $e');
    }
  }

  @override
  Future<int> insertAlert(DigitalAlertModel alert) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.insert(
        tableName,
        alert.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      throw AppDatabaseException('Failed to insert alert: $e');
    }
  }

  @override
  Future<int> acknowledgeAlert(int id) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.update(
        tableName,
        {'isAcknowledged': 1},
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      throw AppDatabaseException('Failed to acknowledge alert: $e');
    }
  }

  @override
  Future<int> acknowledgeAllAlerts() async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.update(tableName, {'isAcknowledged': 1});
    } catch (e) {
      throw AppDatabaseException('Failed to acknowledge all alerts: $e');
    }
  }

  @override
  Future<int> getUnacknowledgedCount() async {
    try {
      final db = await AppDatabase.instance.database;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM $tableName WHERE isAcknowledged = 0',
      );
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e) {
      return 0;
    }
  }
}
