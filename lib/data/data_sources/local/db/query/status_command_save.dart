import 'package:flutter/foundation.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:sqflite/sqflite.dart';

import '../db_model/device_status_model.dart';

Future<void> insertDeviceStatus(DeviceStatus status) async {
  final db = await AppDatabase.instance.database;
  await db.insert(
    'device_status',
    status.toMap(),
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  debugPrint("[DEBUG] Device status saved to SQLite");
}

// _telephony.listenIncomingSms(
// onNewMessage: (SmsMessage message) async {
// debugPrint("[DEBUG] Incoming SMS: ${message.body}");
//
// if (message.address == widget.phoneNo) {
// final status =
// parseSmsResponse(message.address!, message.body ?? "");
//
// await insertDeviceStatus(status);
//
// setState(() {
// _responseMessage = "Status saved successfully";
// });
// }
// },
// listenInBackground: false,
// );
Future<DeviceStatus?> getLatestStatus() async {
  final db = await AppDatabase.instance.database;
  final res = await db.query('device_status', orderBy: 'id DESC', limit: 1);

  if (res.isEmpty) return null;

  return DeviceStatus(
    userId: res[0]['user_id'] as int,
    phoneNo: res[0]['phone_no'] as String,
    mainsPower: res[0]['mains_power'] as String,
    solarPower: res[0]['solar_power'] as String,
    battery: res[0]['battery'] as String,
    signal: res[0]['signal'] as String,
    systemStatus: res[0]['system_status'] as String,
    wiredAlarm: res[0]['wired_alarm'] as String,
    rfAlarm: res[0]['rf_alarm'] as String,
    extAlarm: res[0]['ext_alarm'] as String,
    receivedAt: res[0]['received_at'] as String,
    wiredStatus: '',
    rfStatus: '',
  );
}
