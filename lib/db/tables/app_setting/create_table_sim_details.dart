import 'package:sqflite/sqflite.dart';

Future<void> createSimDetailTable(Database db) async {
  await db.execute('''
    CREATE TABLE sim_detail (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      subscription_id INTEGER,
      carrier TEXT NOT NULL,
      number TEXT,
      slot INTEGER

      )
    
  ''');
}

//user_id INTEGER NOT NULL,
// FOREIGN KEY (user_id)
//   REFERENCES users(id)
//   ON DELETE CASCADE
//   ON UPDATE CASCADE
