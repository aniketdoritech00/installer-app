import 'package:di_cqur/db/tables/create_audit_log_table.dart';
import 'package:di_cqur/db/tables/app_setting/create_setting_table.dart';
import 'package:di_cqur/db/tables/app_setting/create_table_sim_details.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../tables/app_setting/create_auth_setting.dart';
import '../tables/create_action_log_table.dart';
import '../tables/create_alarm_trigger.dart';
import '../tables/create_command_log_table.dart';
import '../tables/create_device_status_table.dart';
import '../tables/create_site_table.dart';
import '../tables/create_user_table.dart';
import '../tables/settings/create_dial_count.dart';
import '../tables/settings/create_pannel_user.dart';
import '../tables/settings/create_sync_log.dart';
import '../tables/settings/createZoneMaster.dart';
import '../tables/settings/panel_user_window_map.dart';
import '../tables/settings/zone_enable_check.dart';
import '../tables/settings/zone_property_config.dart';
import 'migrate_site_fk_fix.dart';

class AppDatabase {
  static final AppDatabase instance = AppDatabase._internal();
  static Database? _database;
  static const int _dbVersion = 16;

  AppDatabase._internal();

  Future<void> resetDatabase() async {
    final dbPath = join(await getDatabasesPath(), 'di_cqur_database.db');

    if (AppDatabase._database != null) {
      await AppDatabase._database!.close();
      AppDatabase._database = null;
    }

    await deleteDatabase(dbPath);
    print("Old database deleted. Fresh DB will be created next time!");
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = join(await getDatabasesPath(), 'di_cqur_database.db');
    print("DB path ${dbPath}");
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },

      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        if (oldVersion < 9) {
          await migratePanelUsersAddUniqueConstraint(db);
          await migrateAddPanelCodeWindowMap(db);
        }
        if (oldVersion < 10) {
          await migrateZoneMasterUniqueConstraint(db);
        }
        if (oldVersion < 12) {
          await migrateZoneMasterAddRfLabel(db);
        }
        if (oldVersion < 13) {
          await migrateZoneMasterAddRfStatus(db);
        }
        if (oldVersion < 14) {
          await migrateDeviceStatusAddWiredRfStatus(db);
        }
        if (oldVersion < 15) {
          await migrateDeviceStatusAddWiredRfStatus(db);
        }
        if (oldVersion < 16) {
          await createActionLogTable(db);
        }
      },

      onCreate: (db, version) async {
        await createPanelUserCodeWindowMap(db);
        await createUserTable(db);
        await createDeviceStatusTable(db);
        await createCommandLogTable(db);
        await createActionLogTable(db);
        await createSettingsTable(db);
        await createAuditLogTable(db);
        await createSiteTable(db);
        await createBiometricSettingTable(db);
        await createSimDetailTable(db);
        await createDialCount(db);
        await createUserForPanel(db);
        await createSyncLog(db);
        await createZoneMaster(db);
        await createZoneStatus(db);
        await createAlarmTriggerTable(db);
        await createZonePropertyConfig(db);
      },
    );
  }
}

Future<void> migrateZoneMasterUniqueConstraint(Database db) async {
  await db.execute('ALTER TABLE zone_master RENAME TO zone_master_old');

  await db.execute('''
    CREATE TABLE zone_master (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id INTEGER NOT NULL,
      zone_name TEXT,
      zone_index INTEGER,
      zone_label TEXT,
      zone_rf_label TEXT,
      zone_message TEXT,
      is_active INTEGER NOT NULL DEFAULT 0,
      UNIQUE(site_id, zone_index),
      FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE CASCADE
    )
  ''');

  // Copy data
  await db.execute('''
    INSERT OR IGNORE INTO zone_master
      (site_id, zone_name, zone_index, zone_label, zone_rf_label, zone_message, is_active)
    SELECT site_id, zone_name, zone_index, zone_label, NULL, zone_message, is_active
    FROM zone_master_old
    GROUP BY site_id, zone_index
  ''');

  await db.execute('DROP TABLE zone_master_old');
}

Future<void> migratePanelUsersAddUniqueConstraint(Database db) async {
  await db.execute('ALTER TABLE panel_users RENAME TO panel_users_old');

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

  // Copy old data, keeping only the newest row per (sim, code_id)
  // in case pre-fix duplicates already exist.
  await db.execute('''
    INSERT OR IGNORE INTO panel_users
      (user_id, code_id, panel_sim_number, name, phone_no, user_type,
       userTypeIndex, receiver_group, isActive, created_at)
    SELECT user_id, code_id, panel_sim_number, name, phone_no, user_type,
           userTypeIndex, receiver_group, isActive, created_at
    FROM panel_users_old
    GROUP BY panel_sim_number, code_id
    HAVING id = MAX(id)
  ''');

  await db.execute('DROP TABLE panel_users_old');
}
Future<void> migrateDeviceStatusAddWiredRfStatus(Database db) async {
  try {
    await db.execute('ALTER TABLE device_status ADD COLUMN wired_status TEXT');
    await db.execute('ALTER TABLE device_status ADD COLUMN rf_status TEXT');
  } catch (e) {
    print("Error in migrateDeviceStatusAddWiredRfStatus: $e");
  }
}

Future<void> migrateZoneMasterAddRfStatus(Database db) async {
  try {
    await db.execute(
      'ALTER TABLE zone_master ADD COLUMN is_rf_active INTEGER NOT NULL DEFAULT 1',
    );
    // Also update is_active default behavior for existing rows if needed
    await db.execute('UPDATE zone_master SET is_active = 1 WHERE is_active = 0');
  } catch (e) {
    print("Error in migrateZoneMasterAddRfStatus: $e");
  }
}

Future<void> migrateZoneMasterAddRfLabel(Database db) async {
  try {
    await db.execute('ALTER TABLE zone_master ADD COLUMN zone_rf_label TEXT');
  } catch (e) {
    print("Column zone_rf_label might already exist: $e");
  }
}

Future<void> migrateAddPanelCodeWindowMap(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS panel_code_window_map (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      panel_sim_number TEXT NOT NULL,
      get_code INTEGER NOT NULL,
      slot_0_user_id INTEGER,
      slot_1_user_id INTEGER,
      slot_2_user_id INTEGER,
      slot_3_user_id INTEGER,
      slot_4_user_id INTEGER,
      updated_at TEXT NOT NULL,
      UNIQUE (panel_sim_number, get_code),
      FOREIGN KEY (slot_0_user_id) REFERENCES panel_users(id) ON DELETE SET NULL,
      FOREIGN KEY (slot_1_user_id) REFERENCES panel_users(id) ON DELETE SET NULL,
      FOREIGN KEY (slot_2_user_id) REFERENCES panel_users(id) ON DELETE SET NULL,
      FOREIGN KEY (slot_3_user_id) REFERENCES panel_users(id) ON DELETE SET NULL,
      FOREIGN KEY (slot_4_user_id) REFERENCES panel_users(id) ON DELETE SET NULL
    )
  ''');
}