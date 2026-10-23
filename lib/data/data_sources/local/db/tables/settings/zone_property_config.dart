import 'package:sqflite/sqflite.dart';

/// New table: zone_property_config
/// Linked to zone_master via (site_id, zone_index) — not a hard FK on
/// zone_master.id, since this config is keyed by the logical zone slot
/// (1..N) which is shared between the Wired and RF view of the same zone.
Future<void> createZonePropertyConfig(Database db) async {
  await db.execute('''
    CREATE TABLE zone_property_config (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id INTEGER NOT NULL,
      zone_index INTEGER NOT NULL,
      zone_mode INTEGER,       
      rf_zone_mode INTEGER,   
      response_time INTEGER,   
      zone_type INTEGER,       
      rf_zone_type INTEGER,        
      FOREIGN KEY (site_id) REFERENCES site_master(id)  ON DELETE CASCADE,
      UNIQUE (site_id, zone_index)
    )
  ''');
}

/// Call this alongside createZoneMaster() in your DB initialization,
/// e.g. inside onCreate:
///
/// await createZoneMaster(db);
/// await createZonePropertyConfig(db);
///
/// If the app is already shipped and this is a migration on an existing
/// DB, bump your DB version and add an onUpgrade step instead:
///
/// Future<void> migrateAddZonePropertyConfig(Database db) async {
///   await createZonePropertyConfig(db);
/// }