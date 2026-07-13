import 'package:sqflite/sqflite.dart';

Future<void> createSyncLog(Database db) async {
  await db.execute('''
    CREATE TABLE user_activity_log (
   id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id TEXT NOT NULL,
      panel_sim_number TEXT,
      activity_date TEXT NOT NULL,
      activity_time TEXT NOT NULL,
      value INTEGER NOT NULL,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    )
  ''');
}
