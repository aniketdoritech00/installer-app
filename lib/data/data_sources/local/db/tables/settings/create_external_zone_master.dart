import 'package:sqflite/sqflite.dart';

Future<void> createExternalZoneMaster(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS external_zone_master (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id INTEGER NOT NULL,
      external_zone_index INTEGER NOT NULL,
      zone_index INTEGER,
      zone_label TEXT NOT NULL,
      zone_message TEXT NOT NULL DEFAULT '',
      updated_at TEXT NOT NULL,
      FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE CASCADE,
      UNIQUE(site_id, external_zone_index, zone_index)
    )
  ''');
}
