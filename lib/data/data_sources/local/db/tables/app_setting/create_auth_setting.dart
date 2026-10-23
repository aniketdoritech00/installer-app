import 'package:sqflite/sqflite.dart';

Future<void> createBiometricSettingTable(Database db) async {
  await db.execute('''
    CREATE TABLE auth_settings (
    id INTEGER PRIMARY KEY,
    biometric_enabled INTEGER,
    passcode TEXT
)
  ''');
}





