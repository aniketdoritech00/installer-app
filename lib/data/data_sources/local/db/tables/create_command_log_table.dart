import 'package:sqflite/sqflite.dart';

Future<void> createCommandLogTable(Database db) async {
  await db.execute('''
    CREATE TABLE command_logs (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER,
      phone_no TEXT,
      command TEXT,
      sent_at TEXT,
      status TEXT,
      FOREIGN KEY (user_id) REFERENCES users(id)
    )
  ''');
}
