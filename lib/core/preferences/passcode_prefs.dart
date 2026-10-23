import 'package:shared_preferences/shared_preferences.dart';

class PasscodeService {
  // Save passcode
  Future<void> savePasscode(String key, String vale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('PASS-$key', vale);
  }

  // Get saved passcode
  Future<String?> getPasscode(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('PASS-$key');
  }

  // Delete passcode
  Future<void> deletePasscode(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('PASS-$key');
  }
}
