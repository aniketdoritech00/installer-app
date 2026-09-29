import 'package:sqflite/sqflite.dart';

Future<void> createUserTable(Database db) async {
  await db.execute('''
   CREATE TABLE users (
   id INTEGER PRIMARY KEY AUTOINCREMENT,
   name TEXT NOT NULL,
   email TEXT UNIQUE NOT NULL,
   user_id TEXT,
   phone_no TEXT UNIQUE NOT NULL,
   company TEXT,
   address TEXT,
   password TEXT
)
  ''');
}
