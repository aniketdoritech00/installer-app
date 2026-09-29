import 'package:sqflite/sqflite.dart';

Future<void> createZoneMaster(Database db) async {
  await db.execute('''
    CREATE TABLE zone_master (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id INTEGER NOT NULL,
      zone_name TEXT,
      zone_index INTEGER,
      zone_label TEXT,
      zone_rf_label TEXT,
      zone_message TEXT,
      is_active INTEGER NOT NULL DEFAULT 1,
      is_rf_active INTEGER NOT NULL DEFAULT 1,
      UNIQUE(site_id, zone_index),
      FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE CASCADE
    )
  ''');
}
//ON DELETE CASCADE

// Future<void> createZoneStatus(Database db) async {
//   await db.execute('''
//    CREATE TABLE zone_status (
// id INTEGER PRIMARY KEY AUTOINCREMENT,
// sim_number TEXT NOT NULL,
// zone_index INTEGER NOT NULL,
// zone_name TEXT NOT NULL,
// enabled INTEGER NOT NULL DEFAULT 0
//
// )
//   ''');
//}
//
// Future<void> createZoneLabel(Database db) async {
//   await db.execute('''
//     CREATE TABLE zone_labels (
//      id INTEGER PRIMARY KEY AUTOINCREMENT,
//       user_id TEXT NOT NULL,
//       panel_sim_number TEXT,
//       zone_name TEXT NOT NULL,
//       zone_label TEXT,
//       FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
//     )
//   ''');
// }
//PRIMARY KEY (user_id, zone_name),