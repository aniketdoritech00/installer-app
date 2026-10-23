import 'package:sqflite/sqflite.dart';

Future<void> createAlarmTriggerTable(Database db) async {
  await db.execute('''
    CREATE TABLE alerts (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      phoneNumber TEXT,
      alertType TEXT,
      dateTime TEXT,
      operator TEXT,
      eventType TEXT,
      message TEXT,
      is_request_reset TEXT,
      isAcknowledged INTEGER DEFAULT 0
    )
  ''');
}