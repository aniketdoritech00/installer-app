import 'package:sqflite/sqflite.dart';

Future<void> createDeviceStatusTable(Database db) async {
  await db.execute('''
    CREATE TABLE device_status (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER,
      phone_no TEXT,
      mains_power TEXT,
      solar_power TEXT,
      battery TEXT,
      signal TEXT,
      system_status TEXT,
      silence_status TEXT,
      hooter_status TEXT,
      hooter_status_reported_at TEXT,
      fire_system TEXT,
      wired_zone TEXT,
      rf_zone TEXT,
      wired_status TEXT,
      rf_status TEXT,
      wired_alarm TEXT,
      rf_alarm TEXT,
      ext_alarm TEXT,
      received_at TEXT,
      FOREIGN KEY (user_id) REFERENCES users(id)
    )
  ''');
}
