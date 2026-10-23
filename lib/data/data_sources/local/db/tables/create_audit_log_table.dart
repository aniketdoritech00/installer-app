import 'package:sqflite/sqflite.dart';

Future<void> createAuditLogTable(Database db) async {
  await db.execute('''
    CREATE TABLE logs_audits (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  timestamp TEXT NOT NULL,
  site_id INTEGER,
  site_name TEXT,
  user_id INTEGER,
  user_name TEXT,
  sms_command_text TEXT,
  sms_response_text TEXT,
  command_status TEXT CHECK (
    command_status IN ('sent','delivered','failed','no_response')
  ),
  action_type TEXT CHECK (
    action_type IN ('arm','disarm','reset','health','config')
  ),
  remark TEXT,
  FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE SET NULL,
  FOREIGN KEY (user_id) REFERENCES users(id)
)
  ''');
}
