// ignore_for_file: file_names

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
