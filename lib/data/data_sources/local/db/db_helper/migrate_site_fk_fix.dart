import 'package:sqflite/sqflite.dart';

Future<void> migrateSiteForeignKeys(Database db) async {
  // FK enforcement must be OFF while we drop/rename tables that are
  // referenced by other tables, or SQLite will block the rename too.
  await db.execute('PRAGMA foreign_keys = OFF');

  await db.transaction((txn) async {
    // ---------- zone_master ----------
    await txn.execute('ALTER TABLE zone_master RENAME TO zone_master_old');
    await txn.execute('''
      CREATE TABLE zone_master (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        site_id INTEGER NOT NULL,
        zone_name TEXT,
        zone_index INTEGER,
        zone_label TEXT,
        zone_message TEXT,
        is_active INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE CASCADE
      )
    ''');
    await txn.execute('''
      INSERT INTO zone_master
        (id, site_id, zone_name, zone_index, zone_label, zone_message, is_active)
      SELECT id, site_id, zone_name, zone_index, zone_label, zone_message, is_active
      FROM zone_master_old
    ''');
    await txn.execute('DROP TABLE zone_master_old');

    // ---------- zone_property_config ----------
    await txn.execute(
      'ALTER TABLE zone_property_config RENAME TO zone_property_config_old',
    );
    await txn.execute('''
      CREATE TABLE zone_property_config (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        site_id INTEGER NOT NULL,
        zone_index INTEGER NOT NULL,
        zone_mode INTEGER,
        rf_zone_mode INTEGER,
        response_time INTEGER,
        zone_type INTEGER,
        rf_zone_type INTEGER,
        FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE CASCADE,
        UNIQUE (site_id, zone_index)
      )
    ''');
    await txn.execute('''
      INSERT INTO zone_property_config
        (id, site_id, zone_index, zone_mode, rf_zone_mode, response_time, zone_type, rf_zone_type)
      SELECT id, site_id, zone_index, zone_mode, rf_zone_mode, response_time, zone_type, rf_zone_type
      FROM zone_property_config_old
    ''');
    await txn.execute('DROP TABLE zone_property_config_old');

    // ---------- logs_audits ----------
    await txn.execute('ALTER TABLE logs_audits RENAME TO logs_audits_old');
    await txn.execute('''
      CREATE TABLE logs_audits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp TEXT NOT NULL,
        site_id INTEGER,
        site_name TEXT,
        user_id INTEGER,
        user_name TEXT,
        sms_command_text TEXT,
        sms_response_text TEXT,
        command_status TEXT CHECK (
          command_status IN ('sent','delivered','failed','no_response')
        ),
        action_type TEXT CHECK (
          action_type IN ('arm','disarm','reset','health','config')
        ),
        remark TEXT,
        FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE SET NULL,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');
    await txn.execute('''
      INSERT INTO logs_audits
        (id, timestamp, site_id, site_name, user_id, user_name,
         sms_command_text, sms_response_text, command_status, action_type, remark)
      SELECT id, timestamp, site_id, site_name, user_id, user_name,
             sms_command_text, sms_response_text, command_status, action_type, remark
      FROM logs_audits_old
    ''');
    await txn.execute('DROP TABLE logs_audits_old');
  });

  await db.execute('PRAGMA foreign_keys = ON');
}
