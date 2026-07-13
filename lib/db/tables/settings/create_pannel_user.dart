import 'package:sqflite/sqflite.dart';

Future<void> createUserForPanel(Database db) async {
  await db.execute('''
    CREATE TABLE panel_users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id TEXT,
      code_id INTEGER,
      panel_sim_number TEXT,
      name TEXT,
      phone_no TEXT NOT NULL,
      user_type TEXT,
      userTypeIndex INTEGER,
      receiver_group TEXT,
      isActive INTEGER DEFAULT 1,
      created_at TEXT NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
      UNIQUE (panel_sim_number, code_id)
    )
  ''');
}

// import 'package:sqflite/sqflite.dart';
//
// Future<void> createUserForPanel(Database db) async {
//   await db.execute('''
//     CREATE TABLE panel_users (
//       id INTEGER PRIMARY KEY AUTOINCREMENT,
//       user_id TEXT,
//       code_id INTEGER ,
//       panel_sim_number TEXT,
//       name TEXT,
//       phone_no TEXT NOT NULL,
//       user_type TEXT,
//       userTypeIndex INTEGER,
//       receiver_group TEXT,
//       isActive INTEGER DEFAULT 1,
//       created_at TEXT NOT NULL,
//       FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
//     )
//   ''');
// }
