import 'package:di_cqur/repository/site_repo.dart';
import 'package:di_cqur/shared_preference/passcode_prefs.dart';

import '../../utils/country_code_clener.dart';

class PasscodeUpdate {
  Future<void> updatePasscode(String body, String phone) async {
    print("Calsed inside update Passcode changed by $phone");
    final sender = cleanPhoneNumber(phone);
    final String? passcode = await PasscodeService().getPasscode(sender);
    if (passcode != null) {
      print("Calsed inside update Passcode changed by $phone");
      SiteRepository().updatePanelPinBySim(sender, passcode);
    }
  }
}

class ConfigurationUpdate {
  Future<void> updatePasscode(String body, String phone) async {
    try {
      print("Called inside updatePasscode by $phone");

      final sender = cleanPhoneNumber(phone);

      final String? passcode = await PasscodeService().getPasscode(sender);

      if (passcode != null && passcode.isNotEmpty) {
        print("Passcode fetched successfully => $passcode");

        await SiteRepository().updatePanelPinBySim(sender, passcode);

        print("Panel pin updated successfully for $sender");
      } else {
        print("Passcode not found for $sender");
      }
    } catch (e, stackTrace) {
      print("updatePasscode Error => $e");
      print(stackTrace);
    }
  }

  Future<void> updateZoneLabel(String body, String phone) async {
    try {
      print("Updating zone label for $phone");
      print("Body => $body");

    } catch (e) {
      print("updateZoneLabel Error => $e");
    }
  }

  Future<void> updateZoneProperty(String body, String phone) async {
    try {
      print("Updating zone property for $phone");
      print("Body => $body");

    } catch (e) {
      print("updateZoneProperty Error => $e");
    }
  }

  Future<void> updateZoneMessage(String body, String phone) async {
    try {
      print("Updating zone message for $phone");
      print("Body => $body");


    } catch (e) {
      print("updateZoneMessage Error => $e");
    }
  }

  Future<void> updateRetryTime(String body, String phone) async {
    try {
      print("Updating retry time for $phone");
      print("Body => $body");


    } catch (e) {
      print("updateRetryTime Error => $e");
    }
  }

  Future<void> updateDateTime(String body, String phone) async {
    try {
      print("Updating date & time for $phone");
      print("Body => $body");

      // TODO: Parse and save date/time
    } catch (e) {
      print("updateDateTime Error => $e");
    }
  }

  Future<void> updateSilentMode(String body, String phone) async {
    try {
      print("Updating silent mode for $phone");
      print("Body => $body");

      // TODO: Parse and save silent mode
    } catch (e) {
      print("updateSilentMode Error => $e");
    }
  }

  Future<void> updateAlarmTime(String body, String phone) async {
    try {
      print("Updating alarm time for $phone");
      print("Body => $body");

      // TODO: Parse and save alarm time
    } catch (e) {
      print("updateAlarmTime Error => $e");
    }
  }

  Future<void> updateDelayTime(String body, String phone) async {
    try {
      print("Updating delay time for $phone");
      print("Body => $body");

      // TODO: Parse and save delay time
    } catch (e) {
      print("updateDelayTime Error => $e");
    }
  }
}
