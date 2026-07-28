import 'package:di_cqur/db/db_model/create_site_model.dart';
import 'package:di_cqur/model/alarm_model.dart';
import 'package:di_cqur/utils/app_exports.dart';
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
  // static Future<List<DigitalAlertModel>> getAlertsByPhone(
  //   //String phone
  // ) async {
  //   final db = await AppDatabase.instance.database;
  //
  //   final result = await db.query(
  //     "alerts",
  //     //where: "phoneNumber = ?",
  //     // whereArgs: [phone],
  //     orderBy: "dateTime DESC",
  //   );
  //
  //   return result.map((e) => DigitalAlertModel.fromMap(e)).toList();
  // }

  static Future<List<DigitalAlertModel>> getAlertsByPhone() async {
    try {
      final db = await AppDatabase.instance.database;

      // Fetch alerts and sites
      final results = await Future.wait([
        db.query(
          'alerts',
          orderBy: 'dateTime DESC',
        ),
        db.query(
          'site_master',
          orderBy: 'created_at DESC',
        ),
      ]);

      final alertResults = results[0];
      final siteResults = results[1];

      if (alertResults.isEmpty) {
        return [];
      }

      // Convert to model list
      final alerts = alertResults
          .map((e) => DigitalAlertModel.fromMap(e))
          .toList();

      final sites = siteResults
          .map((e) => SiteMasterModel.fromMap(e))
          .toList();

      // Phone number normalize
      String normalize(String value) {
        return value
            .replaceAll(RegExp(r'[^0-9]'), '')
            .replaceFirst(RegExp(r'^91'), '');
      }

      // Bind site data with alert
      for (final alert in alerts) {
        try {
          alert.siteData = sites.firstWhere(
                (site) =>
            normalize(site.simNumber) ==
                normalize(alert.phoneNumber),
          );

          debugPrint(
            "✅ Matched -> Alert: ${alert.phoneNumber} | "
                "Site: ${alert.siteData?.siteName}",
          );
        } catch (_) {
          alert.siteData = null;

          debugPrint(
            "❌ No Match -> Alert: ${alert.phoneNumber}",
          );
        }
      }

      return alerts;
    } catch (e, stackTrace) {
      debugPrint("getAlertsByPhone Error: $e");
      debugPrintStack(stackTrace: stackTrace);
      return [];
    }
  }
 static String normalizePhone(String phone) {
    return phone
        .replaceAll(RegExp(r'\D'), '') // remove space,-,+
        .replaceFirst(RegExp(r'^91'), ''); // remove country code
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
