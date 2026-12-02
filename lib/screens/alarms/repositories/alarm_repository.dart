import 'package:sqflite/sqflite.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/helper/alarm_time_mismatch_notifier.dart';
import 'package:di_cqur/core/services/trusted_clock_service.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';

class AlarmEventNotifier {
  static final StreamController<void> _controller =
      StreamController<void>.broadcast();

  static Stream<void> get onAlarmEvent => _controller.stream;

  static void notifyAlarmEvent() {
    debugPrint(
      "🔔 [AlarmEventNotifier] Global alarm event notification fired!",
    );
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

      // Save panel alarm time and detect mismatches greater than 15 minutes.
      try {
        await AppPreferences.setLastPanelAlarmTime(
          phone.toString(),
          alert.dateTime,
        );

        final trustedResult = await TrustedClockService().getTrustedTime(
          isOnline: false,
        );
        final deviceNow = trustedResult.trustedLocalTime;
        final diffSeconds = deviceNow
            .difference(alert.dateTime)
            .abs()
            .inSeconds;

        if (diffSeconds > AlarmTimeMismatchNotifier.minimumMismatchSeconds) {
          debugPrint(
            "⚠️ [AlarmRepository] Panel alarm time (${alert.dateTime}) differs from device time ($deviceNow) by $diffSeconds seconds (> 15-minute threshold)!",
          );
          await AlarmTimeMismatchNotifier.notifyMismatch(
            AlarmTimeMismatchEvent(
              phone: phone.toString(),
              message: body.toString(),
              differenceSeconds: diffSeconds,
              alarmTime: alert.dateTime,
              deviceTime: deviceNow,
            ),
          );
        } else {
          await AlarmTimeMismatchNotifier.clearMismatch(phone.toString());
        }
      } catch (e) {
        debugPrint("Failed to save/verify panel alarm time mismatch: $e");
      }

      // 1. REJECT BLANK ALERTS: Never insert alerts with empty details
      if (alert.isBlank) {
        debugPrint(
          "⚠️ [AlarmRepository] Discarded blank alert for phone: $phone",
        );
        return;
      }

      // 2. VERIFY PANEL IS REGISTERED & ENABLED IN APP
      final site = await SiteRepository().getByPhone(phone.toString());
      if (site == null || site.isEnable != 1) {
        debugPrint(
          "⚠️ [AlarmRepository] Discarded alert from unregistered or disabled panel: $phone",
        );
        return;
      }

      // 2. DEDUPLICATION: Prevent inserting duplicate alert within a short time window
      final normPhone = normalizePhone(phone.toString());
      final sixtySecondsAgo = DateTime.now()
          .subtract(const Duration(seconds: 60))
          .toIso8601String();

      final recentAlerts = await db.query(
        "alerts",
        where:
            "(dateTime >= ? OR isAcknowledged = 1) AND (operator = ? OR message = ?)",
        whereArgs: [sixtySecondsAgo, alert.operator, alert.message],
        orderBy: "id DESC",
        limit: 10,
      );

      final isDuplicate = recentAlerts.any((row) {
        final existingPhone = normalizePhone(
          row['phoneNumber']?.toString() ?? '',
        );
        final phoneMatches =
            existingPhone == normPhone ||
            (existingPhone.length >= 8 && normPhone.endsWith(existingPhone)) ||
            (normPhone.length >= 8 && existingPhone.endsWith(normPhone));
        if (!phoneMatches) return false;

        final exOp = (row['operator']?.toString() ?? '').trim();
        final exMsg = (row['message']?.toString() ?? '').trim();
        final exType = (row['eventType']?.toString() ?? '').trim();

        return (exOp.isNotEmpty &&
                exOp == alert.operator &&
                exMsg == alert.message) ||
            (exOp.isNotEmpty &&
                exOp == alert.operator &&
                exType == alert.eventType);
      });

      if (isDuplicate) {
        debugPrint(
          "🛑 [AlarmRepository] Duplicate alert prevented for $phone (${alert.operator}: ${alert.message})",
        );
        AlarmEventNotifier.notifyAlarmEvent();
        return;
      }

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

      // 1. Clean up legacy/corrupt blank alerts directly in DB
      await db.delete(
        'alerts',
        where:
            "(operator IS NULL OR TRIM(operator) = '') AND "
            "(message IS NULL OR TRIM(message) = '') AND "
            "(eventType IS NULL OR TRIM(eventType) = '')",
      );

      // 2. Query alerts that have real details
      final results = await Future.wait([
        db.query(
          'alerts',
          where:
              "TRIM(operator) != '' OR TRIM(message) != '' OR TRIM(eventType) != ''",
          orderBy: 'dateTime DESC',
        ),
        db.query('site_master', orderBy: 'created_at DESC'),
      ]);

      final alertResults = results[0];
      final siteResults = results[1];

      if (alertResults.isEmpty) {
        return [];
      }

      final alerts = alertResults
          .map((e) => DigitalAlertModel.fromMap(e))
          .where((a) => !a.isBlank)
          .toList();

      final sites = siteResults.map((e) => SiteMasterModel.fromMap(e)).toList();

      String normalize(String value) {
        return value
            .replaceAll(RegExp(r'[^0-9]'), '')
            .replaceFirst(RegExp(r'^91'), '');
      }

      // 3. In-memory deduplication: filter out consecutive duplicate alerts
      final List<DigitalAlertModel> uniqueAlerts = [];
      for (final alert in alerts) {
        final isDupe = uniqueAlerts.any(
          (existing) =>
              normalize(existing.phoneNumber) == normalize(alert.phoneNumber) &&
              existing.operator == alert.operator &&
              existing.message == alert.message &&
              existing.dateTime.difference(alert.dateTime).inSeconds.abs() <=
                  30,
        );
        if (!isDupe) {
          uniqueAlerts.add(alert);
        }
      }

      for (final alert in uniqueAlerts) {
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
      return uniqueAlerts;
    } catch (e, stackTrace) {
      debugPrint("getAlertsByPhone Error: $e");
      debugPrintStack(stackTrace: stackTrace);
      return [];
    }
  }

  static String normalizePhone(String phone) {
    return phone.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^91'), '');
  }

  static Future<int> updateAlertByPhone(
    String phone,
    Map<String, dynamic> data,
  ) async {
    final db = await AppDatabase.instance.database;
    final cleanPhone = normalizePhone(phone);
    final last10 = cleanPhone.length >= 10
        ? cleanPhone.substring(cleanPhone.length - 10)
        : cleanPhone;

    final result = await db.update(
      "alerts",
      data,
      where:
          "phoneNumber = ? OR phoneNumber = ? OR phoneNumber LIKE ? OR phoneNumber LIKE ?",
      whereArgs: [phone, cleanPhone, "%$cleanPhone", "%$last10"],
    );

    AlarmEventNotifier.notifyAlarmEvent();
    return result;
  }

  static Future<int> updateAlertAcknowledgedByPhone(String phone) async {
    final db = await AppDatabase.instance.database;
    final cleanPhone = normalizePhone(phone);
    final last10 = cleanPhone.length >= 10
        ? cleanPhone.substring(cleanPhone.length - 10)
        : cleanPhone;

    // 1. First attempt direct SQL update matching various phone patterns
    int result = await db.update(
      "alerts",
      {"isAcknowledged": 0, "is_request_reset": ""},
      where:
          "(phoneNumber = ? OR phoneNumber = ? OR phoneNumber LIKE ? OR phoneNumber LIKE ?) AND (isAcknowledged != 0)",
      whereArgs: [phone, cleanPhone, "%$cleanPhone", "%$last10"],
    );

    // 2. Comprehensive check: Find any remaining active alerts matching normalized digits or site SIM
    try {
      final activeAlerts = await db.query(
        "alerts",
        columns: ["id", "phoneNumber"],
        where: "isAcknowledged != 0",
      );

      final matchingIds = <int>{};
      for (final row in activeAlerts) {
        final id = row["id"] as int?;
        final rowPhone = row["phoneNumber"]?.toString() ?? "";
        final rowClean = normalizePhone(rowPhone);
        final rowLast10 = rowClean.length >= 10
            ? rowClean.substring(rowClean.length - 10)
            : rowClean;

        if (id != null) {
          if (rowPhone == phone ||
              rowClean == cleanPhone ||
              (rowLast10.isNotEmpty && rowLast10 == last10)) {
            matchingIds.add(id);
          }
        }
      }

      // Check site_master: if sender matches any site SIM, include all alerts matching that site's SIM
      final sites = await db.query("site_master");
      for (final s in sites) {
        final sim = s["sim_number"]?.toString() ?? "";
        final simClean = normalizePhone(sim);
        final simLast10 = simClean.length >= 10
            ? simClean.substring(simClean.length - 10)
            : simClean;

        if (sim == phone ||
            simClean == cleanPhone ||
            (simLast10.isNotEmpty && simLast10 == last10)) {
          // This site matches the reset sender. Match all active alerts for this site's SIM
          for (final row in activeAlerts) {
            final id = row["id"] as int?;
            final rowPhone = row["phoneNumber"]?.toString() ?? "";
            final rowClean = normalizePhone(rowPhone);
            final rowLast10 = rowClean.length >= 10
                ? rowClean.substring(rowClean.length - 10)
                : rowClean;
            if (id != null &&
                (rowClean == simClean ||
                    (rowLast10.isNotEmpty && rowLast10 == simLast10))) {
              matchingIds.add(id);
            }
          }
        }
      }

      if (matchingIds.isNotEmpty) {
        final idPlaceholders = List.filled(matchingIds.length, '?').join(',');
        final count = await db.update(
          "alerts",
          {"isAcknowledged": 0, "is_request_reset": ""},
          where: "id IN ($idPlaceholders)",
          whereArgs: matchingIds.toList(),
        );
        result += count;
      }
    } catch (e) {
      debugPrint("⚠️ [AlarmRepository] Secondary matching error: $e");
    }

    debugPrint(
      "🟢 [AlarmRepository] Reset $result alerts for $phone ($last10)",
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
