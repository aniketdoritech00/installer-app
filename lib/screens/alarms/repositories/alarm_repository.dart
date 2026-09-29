import 'package:sqflite/sqflite.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/data/models/create_site_model.dart';

class AlarmEventNotifier {
  static final StreamController<void> _controller =
      StreamController<void>.broadcast();

  static Stream<void> get onAlarmEvent => _controller.stream;

  static void notifyAlarmEvent() {
    debugPrint("🔔 [AlarmEventNotifier] Global alarm event notification fired!");
    if (!_controller.isClosed) {
      _controller.add(null);
    }
  }
}

class AlarmRepository {
  static Future<void> insertAlert(dynamic body, dynamic phone) async {
    try {
      final db = await AppDatabase.instance.database;

      final alert = DigitalAlertModel.parse(body.toString(), phone.toString());
      debugPrint("✅ Parsed DigitalAlertModel: ${alert.toMap()}");

      await db.insert(
        "alerts",
        alert.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      debugPrint("Alarm saved successfully");
      AlarmEventNotifier.notifyAlarmEvent();
    } catch (e, st) {
      debugPrint("Failed to save alarm: $e");
      debugPrint(st.toString());
    }
  }

  static Future<List<DigitalAlertModel>> getAlertsByPhone() async {
    try {
      final db = await AppDatabase.instance.database;

      final results = await Future.wait([
        db.query('alerts', orderBy: 'dateTime DESC'),
        db.query('site_master', orderBy: 'created_at DESC'),
      ]);

      final alertResults = results[0];
      final siteResults = results[1];

      if (alertResults.isEmpty) {
        return [];
      }

      final alerts = alertResults
          .map((e) => DigitalAlertModel.fromMap(e))
          .toList();

      final sites = siteResults.map((e) => SiteMasterModel.fromMap(e)).toList();

      String normalize(String value) {
        return value
            .replaceAll(RegExp(r'[^0-9]'), '')
            .replaceFirst(RegExp(r'^91'), '');
      }

      for (final alert in alerts) {
        try {
          alert.siteData = sites.firstWhere(
            (site) => normalize(site.simNumber) == normalize(alert.phoneNumber),
          );

          debugPrint(
            "✅ Matched -> Alert: ${alert.phoneNumber} | "
            "Site: ${alert.siteData?.siteName}",
          );
        } catch (_) {
          alert.siteData = null;

          debugPrint("❌ No Match -> Alert: ${alert.phoneNumber}");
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
        .replaceAll(RegExp(r'\D'), '')
        .replaceFirst(RegExp(r'^91'), '');
  }

  static Future<int> updateAlertByPhone(
    String phone,
    Map<String, dynamic> data,
  ) async {
    final db = await AppDatabase.instance.database;

    final result = await db.update(
      "alerts",
      data,
      where: "phoneNumber = ?",
      whereArgs: [phone],
    );

    AlarmEventNotifier.notifyAlarmEvent();
    return result;
  }

  static Future<int> updateAlertAknowledgedByPhone(String phone) async {
    final db = await AppDatabase.instance.database;

    final result = await db.update(
      "alerts",
      {"isAcknowledged": 0, "is_request_reset": ""},
      where: "phoneNumber = ?",
      whereArgs: [phone],
    );

    AlarmEventNotifier.notifyAlarmEvent();
    return result;
  }

  static Future<void> acknowledgeAlert(
    String dateTime,
    String? isRequestReset,
  ) async {
    final db = await AppDatabase.instance.database;

    debugPrint("Updating reset request status for dateTime: $dateTime");

    int rows = await db.update(
      "alerts",
      {"is_request_reset": isRequestReset},
      where: "dateTime = ?",
      whereArgs: [dateTime],
    );

    debugPrint("🟢 Rows Updated: $rows");
    AlarmEventNotifier.notifyAlarmEvent();
  }

  static Future<void> deleteAllAlerts() async {
    try {
      final db = await AppDatabase.instance.database;

      final count = await db.delete("alerts");

      debugPrint("✅ Deleted $count alerts");
      AlarmEventNotifier.notifyAlarmEvent();
    } catch (e, st) {
      debugPrint("❌ Failed to delete alerts: $e");
      debugPrint(st.toString());
    }
  }
}
