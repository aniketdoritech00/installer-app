
import 'package:sqflite/sqflite.dart';

Future<void> createZoneStatus(Database db) async {
await db.execute('''
   CREATE TABLE zone_status (
id INTEGER PRIMARY KEY AUTOINCREMENT,
sim_number TEXT NOT NULL,
zone_index INTEGER NOT NULL,
zone_name TEXT NOT NULL,
enabled INTEGER NOT NULL DEFAULT 0

)
  ''');
}