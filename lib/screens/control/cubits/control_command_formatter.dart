
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/settings/repositories/sim_details_repo.dart';

/// Resolves the final SMS command string for a given raw command and phone number.
///
/// Supports all three SMS protocol modes:
///   - `none`        → command sent as-is
///   - `passcode`    → `{userId}{pin} {command}`
///   - `id-passcode` → `{pin} {command}`
class ControlCommandFormatter {
  final SiteRepository siteRepository;
  final SimDetailRepository simDetailRepository;

  const ControlCommandFormatter({
    required this.siteRepository,
    required this.simDetailRepository,
  });

  /// Returns the formatted command string ready to be sent via SMS,
  /// or `null` if the site or SIM could not be resolved.
  Future<String?> format(String command, String phoneNo) async {
    // ── Resolve site ──────────────────────────────────────────────────────────
    final site = await siteRepository.getByPhone(phoneNo);
    if (site == null) {
      debugPrint('[CommandFormatter] Site not found for $phoneNo, using raw command: $command');
      return command;
    }


    // ── Build formatted command ───────────────────────────────────────────────
    final protectionMode = site.smsProtocolType.toLowerCase();
    final int panelPin = int.tryParse(site.panelPin) ?? 0;
    final String userIdPin =
        site.panelUserID.isNotEmpty ? site.panelUserID.padLeft(1, '0') : '';

    final bool isIdPasscode = protectionMode == 'id-passcode';
    final bool isPasscode = protectionMode == 'passcode';

    if (isPasscode || isIdPasscode) {
      // passcode    → "{userId}{pin} {command}"
      // id-passcode → "{pin} {command}"
      return isPasscode ? '$userIdPin$panelPin $command' : '$panelPin $command';
    }

    return command;
  }

  /// Builds a formatted command using explicit override values.
  ///
  /// Used when creating a new site before it is persisted to the DB,
  /// so there is no phone-based lookup available.
  String formatWithOverride({
    required String command,
    required String? overrideProtocol,
    required String? overridePin,
    required String? overrideUserId,
  }) {
    if (overrideProtocol == null) return command;

    final pin = overridePin ?? '';
    final userId = (overrideUserId ?? '').padLeft(2, '0');

    if (overrideProtocol == 'Passcode') {
      return '$userId$pin $command';
    } else if (overrideProtocol == 'ID-Passcode') {
      return '$pin $command';
    }

    return command;
  }
}
