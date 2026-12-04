import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';
import 'package:material_ui/material_ui.dart';

class PanelUserDataReader {
  final String name;
  final String mobile;
  final int userRole;
  final int receiverGroup;
  final int panelCode;

  PanelUserDataReader({
    required this.name,
    required this.mobile,
    required this.userRole,
    required this.receiverGroup,
    required this.panelCode,
  });

  PanelUserModel toModel(String simNumber) {
    debugPrint('=== [PanelUserDataReader] toModel() ===');
    debugPrint(
      'Name: $name, '
      'Mobile: $mobile, '
      'Role: $userRole, '
      'Group: $receiverGroup, '
      'PanelCode: $panelCode, '
      'SIM: $simNumber',
    );

    const userRoles = [
      'DISABLE',
      'ADMIN',
      'ONLY_ARM',
      'ONLY_DISARM',
      'ARM_DISARM',
    ];

    final resolvedRole = userRole >= 0 && userRole < userRoles.length
        ? userRoles[userRole]
        : 'UNKNOWN';

    return PanelUserModel(
      panelSimNumber: simNumber,
      name: name,
      panelCode: panelCode,
      phoneNo: mobile,
      userType: resolvedRole,
      userTypeIndex: userRole,
      receiverGroup: receiverGroup.toString(),
      createdAt: DateTime.now().toIso8601String(),
    );
  }
}

class ParsedUSPData {
  final String code;
  final List<PanelUserDataReader> users;

  ParsedUSPData({required this.code, required this.users});
}

/// Parses a DIGITALS ALERT / USP response.
///
/// Blank name, mobile, role and receiver group values are allowed.
/// Blank numeric values default to 0.
///
/// IMPORTANT:
/// The record boundary and field layout must match the actual
/// panel protocol. This implementation assumes records are
/// separated by ',,' and each record contains:
/// NAME,MOBILE,USER_ROLE,RECEIVER_GROUP
ParsedUSPData parseUSPData(String input) {
  debugPrint('=== [parseUSPData] Started ===');

  final normalized = input.trim();

  if (normalized.isEmpty) {
    return ParsedUSPData(code: '0', users: []);
  }

  var payload = normalized;

  // Remove message header (DIGITALS ALERT:)
  payload = payload
      .replaceFirst(RegExp(r'^DIGITALS\s+ALERT:?\s*', caseSensitive: false), '')
      .trim();

  // Remove optional USP prefix
  payload = payload
      .replaceFirst(RegExp(r'^USP\s*', caseSensitive: false), '')
      .trim();

  debugPrint('Payload: $payload');

  String code = '0';
  int windowStart = 0;
  final users = <PanelUserDataReader>[];

  // Split records by '%' (or newline) if present
  List<String> rawRecords;
  if (payload.contains('%')) {
    rawRecords = payload
        .split('%')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  } else if (payload.contains('\n')) {
    rawRecords = payload
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  } else {
    rawRecords = [payload];
  }

  for (int i = 0; i < rawRecords.length; i++) {
    if (users.length >= 5) break;

    final recordStr = rawRecords[i];
    var parts = recordStr.split(',').map((e) => e.trim()).toList();

    // Only the first record can contain the starting window code. Code 0 is
    // valid, so don't use its value to decide whether the header was parsed.
    if (i == 0 &&
        parts.length >= 5 &&
        RegExp(r'^\d{1,3}$').hasMatch(parts[0])) {
      code = parts[0];
      windowStart = int.tryParse(code) ?? 0;
      parts = parts.sublist(1);
    } else if (i == 0 &&
        parts.length == 4 &&
        RegExp(r'^\d{1,3}$').hasMatch(parts[0]) &&
        parts[1].isEmpty) {
      // Format e.g. "9,,1,1" -> code is 9, name is empty
      code = parts[0];
      windowStart = int.tryParse(code) ?? 0;
      parts[0] = '';
    }

    if (parts.length >= 4) {
      final name = parts[0];
      final mobile = parts[1];
      final userRole = parts[2].isEmpty ? 0 : int.tryParse(parts[2]) ?? 0;
      final receiverGroup = parts[3].isEmpty ? 0 : int.tryParse(parts[3]) ?? 0;

      final absoluteIndex = windowStart + users.length;

      users.add(
        PanelUserDataReader(
          name: name,
          mobile: mobile,
          userRole: userRole,
          receiverGroup: receiverGroup,
          panelCode: absoluteIndex,
        ),
      );

      debugPrint(
        'Parsed user [$absoluteIndex]: name="$name", mobile="$mobile", role=$userRole, group=$receiverGroup',
      );
    } else {
      debugPrint(
        'Record skipped due to insufficient parts (${parts.length}): $recordStr',
      );
    }
  }

  debugPrint(
    '=== [parseUSPData] Finished. Code: $code, Users: ${users.length} ===',
  );

  return ParsedUSPData(code: code, users: users);
}
