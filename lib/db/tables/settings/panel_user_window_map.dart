import 'package:sqflite/sqflite.dart';

Future<void> createPanelUserCodeWindowMap(Database db) async {
  await db.execute('''
    CREATE TABLE panel_code_window_map (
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