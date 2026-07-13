import 'package:sqflite/sqflite.dart';
import 'package:sqflite/sqflite.dart';

Future<void> createSiteTable(Database db) async {
  await db.execute('''
    CREATE TABLE site_master (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      site_name TEXT NOT NULL,
      address TEXT,
      panel_type TEXT,
      panel_model TEXT,
      sim_number TEXT,
      sms_protocol_type TEXT,
      panel_user_id TEXT,
      panel_pin TEXT,
      time_zone TEXT,
      business_hours TEXT,
      contact_person_details TEXT,
      number_of_zone TEXT,
      latitude REAL,
      longitude REAL,
      is_enable INTEGER DEFAULT 1, 
      created_at TEXT
    )
  ''');
}

// Future<void> createSiteTable(Database db) async {
//   await db.execute('''
//     CREATE TABLE site_master (
//   id INTEGER PRIMARY KEY AUTOINCREMENT,
//   site_name TEXT NOT NULL,
//   address TEXT,
//   panel_type TEXT,
//   panel_model TEXT,
//   sim_number TEXT,
//   sms_protocol_type TEXT,
//   panel_user_id TEXT,
//   panel_pin TEXT,
//   time_zone TEXT,
//   business_hours TEXT,
//   contact_person_details TEXT,
//   number_of_zone TEXT,
//   created_at TEXT
// )
//   ''');
// }
//protection_mode TEXT,
//  panel_type TEXT CHECK(panel_type IN ('security','fire','hybrid')),
