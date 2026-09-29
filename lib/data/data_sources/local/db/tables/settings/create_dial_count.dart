import 'package:sqflite/sqflite.dart';

Future<void> createDialCount(Database db) async {
  await db.execute('''
    CREATE TABLE dial_counts (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id TEXT NOT NULL,
      panel_sim_number TEXT,
      dial_count INTEGER ,
      retry_count INTEGER,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    )
  ''');
}