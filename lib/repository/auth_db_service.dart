import 'package:di_cqur/db/db_helper/helper.dart';
import '../db/db_model/auth_setting_mosel.dart';

class AuthDbService {

  /// Get auth settings
  static Future<AuthSettings?> getAuthSettings() async {
    final db = await AppDatabase.instance.database;

    final res = await db.query(
      'auth_settings',
      limit: 1,
    );

    if (res.isNotEmpty) {
      return AuthSettings.fromMap(res.first);
    }
    return null;
  }
  static Future<bool> isBiometricEnabled() async {
    final settings = await getAuthSettings();
    return settings?.biometricEnabled ?? false;
  }

  /// Save passcode + enable biometric
  static Future<void> savePasscodeAndEnableBiometric(String passcode) async {
    final db = await AppDatabase.instance.database;

    final existing = await db.query('auth_settings', limit: 1);

    if (existing.isEmpty) {
      // INSERT
      await db.insert('auth_settings', {
        'passcode': passcode,
        //'biometric_enabled': 1,
      });
    } else {
      // UPDATE
      await db.update(
        'auth_settings',
        {
          'passcode': passcode,
         // 'biometric_enabled': 1,
        },
      );
    }
  }

  /// Enable / Disable biometric only
  static Future<void> updateBiometric(bool enabled) async {
    final db = await AppDatabase.instance.database;

    final existing = await db.query('auth_settings', limit: 1);

    if (existing.isEmpty) {
      await db.insert('auth_settings', {
        'biometric_enabled': enabled ? 1 : 0,
        'passcode': '', // Or some default
      });
    } else {
      await db.update(
        'auth_settings',
        {'biometric_enabled': enabled ? 1 : 0},
      );
    }
  }
  static Future<String?> getStoredPasscode() async {
    final settings = await getAuthSettings();
    return settings?.passcode;
  }
}

