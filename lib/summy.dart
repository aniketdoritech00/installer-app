import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'model/alarm_model.dart';
import 'service/alarm_vibration_ring.dart';

// Future<void> saveAlert(DigitalAlertModel alert) async {
//   final prefs = await SharedPreferences.getInstance();
//
//   List<String> alerts = prefs.getStringList("alarm_alerts") ?? [];
//
//   alerts.add(jsonEncode(alert.toMap()));
//
//   await prefs.setStringList("alarm_alerts", alerts);
// }
// Future<void> saveAlert(DigitalAlertModel alert) async {
//   print("📌 saveAlert() called");
//
//   final prefs = await SharedPreferences.getInstance();
//   print("📌 SharedPreferences instance loaded");
//
//   List<String> alerts = prefs.getStringList("alarm_alerts") ?? [];
//   print("📌 Existing alerts count: ${alerts.length}");
//
//   final alertJson = jsonEncode(alert.toMap());
//   print("📌 New Alert JSON: $alertJson");
//
//   alerts.add(alertJson);
//   print("📌 Alert added to list. New count: ${alerts.length}");
//
//   final result = await prefs.setStringList("alarm_alerts", alerts);
//
//   if (result) {
//     print("✅ Alert saved successfully");
//   } else {
//     print("❌ Failed to save alert");
//   }
// }
// Future<List<DigitalAlertModel>> getSavedAlerts() async {
//   final prefs = await SharedPreferences.getInstance();
//
//   final List<String> alerts = prefs.getStringList("alarm_alerts") ?? [];
//
//   print("📥 Loaded alerts from storage: ${alerts.length}");
//
//   return alerts
//       .map((e) => DigitalAlertModel.fromMap(jsonDecode(e)))
//       .toList();
// }
class AlarmHistoryPage extends StatefulWidget {
  const AlarmHistoryPage({super.key});

  @override
  State<AlarmHistoryPage> createState() => _AlarmHistoryPageState();
}

class _AlarmHistoryPageState extends State<AlarmHistoryPage> {

  List<DigitalAlertModel> alerts = [];

  @override
  void initState() {
    super.initState();
    loadAlerts();
  }

  void loadAlerts() async {
     AlarmSoundService.stopAlarm();
    alerts = await AlarmStorageService().getSavedAlerts();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(title: Text("Alarm"),),
      body: ListView.builder(
        itemCount: alerts.length,
        itemBuilder: (context, index) {
      
          final alert = alerts[index];
      
          return Card(
            margin: const EdgeInsets.all(10),
            child: ListTile(
              leading: const Icon(Icons.warning, color: Colors.red),
              title: Text(alert.message),
              subtitle: Text("${alert.phoneNumber} • ${alert.eventType}"),
              trailing: Text(alert.dateTime.toString()),
            ),
          );
        },
      ),
    );
  }
}

// buildTypes {
// release {
// shrinkResources false
// minifyEnabled false
// }
// }



class AlarmStorageService {

  static const String _key = "alarm_alerts";

  /// Save Alert
  Future<void> saveAlert(dynamic body , dynamic address) async {
    print("📌 saveAlert() called");
    final alert = DigitalAlertModel.parse(body, address);
    final prefs = await SharedPreferences.getInstance();
    print("📌 SharedPreferences instance loaded");

    List<String> alerts = prefs.getStringList(_key) ?? [];
    print("📌 Existing alerts count: ${alerts.length}");

    final alertJson = jsonEncode(alert.toMap());
    print("📌 New Alert JSON: $alertJson");

    alerts.add(alertJson);
    print("📌 Alert added to list. New count: ${alerts.length}");

    final result = await prefs.setStringList(_key, alerts);

    if (result) {
      print("✅ Alert saved successfully");
    } else {
      print("❌ Failed to save alert");
    }
  }

  /// Load Alerts
  Future<List<DigitalAlertModel>> getSavedAlerts() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.reload(); // important when using background isolate

    final List<String> alerts = prefs.getStringList(_key) ?? [];

    print("📥 Loaded alerts from storage: ${alerts.length}");

    return alerts
        .map((e) => DigitalAlertModel.fromMap(jsonDecode(e)))
        .toList();
  }

  /// Clear Alerts (optional utility)
  Future<void> clearAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    print("🗑 All alerts cleared");
  }
}