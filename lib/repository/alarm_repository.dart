import 'package:di_cqur/model/alarm_model.dart';
import 'package:sqflite/sqflite.dart';

import '../db/db_helper/helper.dart';
import '../utils/country_code_clener.dart';

class AlarmRepository {
  static Future<void> insertAlert(dynamic body, dynamic phone) async {
    try {
      final db = await AppDatabase.instance.database;

      final alert = DigitalAlertModel.parse(body.toString(), phone.toString());
      print("✅ Parsed DigitalAlertModel: ${alert.toMap()}");

      await db.insert(
        "alerts",
        alert.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      print("Alarm saved successfully");
    } catch (e, st) {
      print("Failed to save alarm: $e");
      print(st);
    }
  }

  // static Future<void> insertAlert(dynamic body , dynamic phone) async {
  //   final db = await AppDatabase.instance.database;
  //   final alert = DigitalAlertModel.parse(body, phone);
  //   await db.insert(
  //     "alerts",
  //     alert.toMap(),
  //     conflictAlgorithm: ConflictAlgorithm.replace,
  //   );
  // }

  /// GET ALERTS BY PHONE NUMBER
  static Future<List<DigitalAlertModel>> getAlertsByPhone(
    //String phone
  ) async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      "alerts",
      //where: "phoneNumber = ?",
      // whereArgs: [phone],
      orderBy: "dateTime DESC",
    );

    return result.map((e) => DigitalAlertModel.fromMap(e)).toList();
  }

  /// UPDATE ALERT BY PHONE NUMBER
  static Future<int> updateAlertByPhone(
    String phone,
    Map<String, dynamic> data,
  ) async {
    final db = await AppDatabase.instance.database;

    return await db.update(
      "alerts",
      data,
      where: "phoneNumber = ?",
      whereArgs: [phone],
    );
  }

  static Future<int> updateAlertAknowledgedByPhone(String phone) async {
    //final simNumber = cleanPhoneNumber(phone);
    final db = await AppDatabase.instance.database;

    return await db.update(
      "alerts",
      {"isAcknowledged": 0 , "is_request_reset": ""},
      where: "phoneNumber = ?",
      whereArgs: [phone],
    );
  }

  static Future<void> acknowledgeAlert(
    String dateTime,
    String? isRequestReset,
  ) async {
    final db = await AppDatabase.instance.database;

    print("Updating alert for dateTime: $dateTime");

    int rows = await db.update(
      "alerts",
      {"isAcknowledged": 0, "is_request_reset": isRequestReset},
      where: "dateTime = ?",
      whereArgs: [dateTime],
    );

    print("🟢 Rows Updated: $rows");

    /// Verify updated record
    final result = await db.query(
      "alerts",
      where: "dateTime = ?",
      whereArgs: [dateTime],
    );

    print("📦 Updated Record: $result");
  }

  static Future<void> deleteAllAlerts() async {
    try {
      final db = await AppDatabase.instance.database;

      final count = await db.delete("alerts");

      print("✅ Deleted $count alerts");
    } catch (e, st) {
      print("❌ Failed to delete alerts: $e");
      print(st);
    }
  }
  //   static Future<void> acknowledgeAlert(String dateTime) async {
  //     final db = await AppDatabase.instance.database;
  //
  //     await db.update(
  //       "alerts",
  //       {"isAcknowledged": 0},
  //       where: "dateTime = ?",
  //       whereArgs: [dateTime],
  //     );
  //   }
}
