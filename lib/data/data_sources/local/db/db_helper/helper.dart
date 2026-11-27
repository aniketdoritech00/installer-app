// Database Helper Singleton
import 'package:di_cqur/data/data_sources/local/db/tables/app_setting/create_auth_setting.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/app_setting/create_setting_table.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/app_setting/create_table_sim_details.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/create_action_log_table.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/create_alarm_trigger.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/create_audit_log_table.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/create_command_log_table.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/create_device_status_table.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/create_pending_commands_table.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/create_site_table.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/create_user_table.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/settings/createZoneMaster.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/settings/create_external_zone_master.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/settings/create_dial_count.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/settings/create_pannel_user.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/settings/create_sync_log.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/settings/panel_user_window_map.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/settings/zone_enable_check.dart';
import 'package:di_cqur/data/data_sources/local/db/tables/settings/zone_property_config.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static final AppDatabase instance = AppDatabase._internal();
  static Database? _database;
  static const int _dbVersion = 21;

  AppDatabase._internal();

  Future<void> resetDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'app_database.db');
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    await deleteDatabase(path);
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('app_database.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    debugPrint("DB path $dbPath");

    return await openDatabase(
      path,
      version: _dbVersion,
      onConfigure: _onConfigure,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.rawQuery('PRAGMA journal_mode=WAL');
    await db.rawQuery('PRAGMA busy_timeout = 5000');
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _createDB(Database db, int version) async {
    await createUserTable(db);
    await createSiteTable(db);
    await createDeviceStatusTable(db);
    await createCommandLogTable(db);
    await createActionLogTable(db);
    await createBiometricSettingTable(db);
    await createAlarmTriggerTable(db);

    await createZoneMaster(db);
    await createExternalZoneMaster(db);
    await createZonePropertyConfig(db);
    await createUserForPanel(db);
    await createDialCount(db);
    await createSyncLog(db);
    await createZoneStatus(db);

    await createPanelUserCodeWindowMap(db);

    await createSettingsTable(db);
    await createAuditLogTable(db);

    await createSimDetailTable(db);
    await createPendingCommandsTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await createBiometricSettingTable(db);
    }
    if (oldVersion < 3) {
      await createAlarmTriggerTable(db);
    }
    if (oldVersion < 4) {
      await createZoneMaster(db);
      await createZonePropertyConfig(db);
      await createUserForPanel(db);
      await createDialCount(db);
      await createSyncLog(db);
    }
    if (oldVersion < 5) {
      await createZoneStatus(db);
    }
    if (oldVersion < 6) {
      await createPanelUserCodeWindowMap(db);
    }
    if (oldVersion < 7) {
      await createSettingsTable(db);
    }

    if (oldVersion < 8) {
      await createAuditLogTable(db);
    }

    if (oldVersion < 10) {
      await createSimDetailTable(db);
    }

    if (oldVersion < 12) {
      try {
        await db.execute(
          "ALTER TABLE site_master ADD COLUMN isEnable INTEGER DEFAULT 1",
        );
      } catch (_) {}
    }

    if (oldVersion < 13) {
      try {
        await db.execute("ALTER TABLE users ADD COLUMN phoneNo TEXT");
      } catch (_) {}
      try {
        await db.execute("ALTER TABLE users ADD COLUMN company TEXT");
      } catch (_) {}
      try {
        await db.execute("ALTER TABLE users ADD COLUMN address TEXT");
      } catch (_) {}
      try {
        await db.execute("ALTER TABLE users ADD COLUMN password TEXT");
      } catch (_) {}
    }

    if (oldVersion < 14) {
      try {
        await db.execute(
          "ALTER TABLE pannel_users ADD COLUMN user_type TEXT DEFAULT 'Master'",
        );
      } catch (_) {}
      try {
        await db.execute(
          "ALTER TABLE pannel_users ADD COLUMN user_type_index INTEGER DEFAULT 0",
        );
      } catch (_) {}
      try {
        await db.execute(
          "ALTER TABLE pannel_users ADD COLUMN receiver_group TEXT DEFAULT 'Group 1'",
        );
      } catch (_) {}
    }

    if (oldVersion < 15) {
      try {
        await db.execute(
          "ALTER TABLE site_master ADD COLUMN protection_mode TEXT DEFAULT 'Caller ID'",
        );
      } catch (_) {}
    }

    if (oldVersion < 16) {
      try {
        await db.execute("ALTER TABLE pannel_users ADD COLUMN created_at TEXT");
      } catch (_) {}
      try {
        await db.execute("ALTER TABLE pannel_users ADD COLUMN panel_code TEXT");
      } catch (_) {}
    }

    if (oldVersion < 17) {
      try {
        await db.execute(
          "ALTER TABLE device_status ADD COLUMN silence_status TEXT",
        );
      } catch (_) {}
      try {
        await db.execute(
          "ALTER TABLE device_status ADD COLUMN hooter_status TEXT",
        );
      } catch (_) {}
    }

    if (oldVersion < 18) {
      try {
        await db.execute(
          "ALTER TABLE device_status ADD COLUMN fire_system TEXT",
        );
      } catch (_) {}
      try {
        await db.execute(
          "ALTER TABLE device_status ADD COLUMN wired_zone TEXT",
        );
      } catch (_) {}
      try {
        await db.execute("ALTER TABLE device_status ADD COLUMN rf_zone TEXT");
      } catch (_) {}
    }

    if (oldVersion < 19) {
      await db.transaction((txn) async {
        await createPendingCommandsTable(txn);

        try {
          await txn.execute(
            "ALTER TABLE command_logs ADD COLUMN panel_id INTEGER",
          );
        } catch (_) {}
        try {
          await txn.execute(
            "ALTER TABLE command_logs ADD COLUMN attempt INTEGER DEFAULT 1",
          );
        } catch (_) {}
        try {
          await txn.execute(
            "ALTER TABLE action_logs ADD COLUMN panel_id INTEGER",
          );
        } catch (_) {}
        try {
          await txn.execute(
            "ALTER TABLE action_logs ADD COLUMN attempt INTEGER DEFAULT 1",
          );
        } catch (_) {}
      });
    }

    if (oldVersion < 20) {
      final columns = await db.rawQuery('PRAGMA table_info(device_status)');
      if (!columns.any(
        (column) => column['name'] == 'hooter_status_reported_at',
      )) {
        await db.execute(
          "ALTER TABLE device_status ADD COLUMN hooter_status_reported_at TEXT",
        );
      }
    }

    if (oldVersion < 21) {
      await createExternalZoneMaster(db);
    }
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
