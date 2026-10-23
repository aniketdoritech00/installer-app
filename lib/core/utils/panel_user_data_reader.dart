import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';
import 'package:flutter/material.dart';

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

  // Remove message header.
  payload = payload
      .replaceFirst(RegExp(r'^DIGITALS\s+ALERT:?\s*', caseSensitive: false), '')
      .trim();

  // Remove optional USP prefix.
  payload = payload
      .replaceFirst(RegExp(r'^USP\s*', caseSensitive: false), '')
      .trim();

  // Extract leading index/window code.
  final codeMatch = RegExp(r'^(\d{1,3})\s*,').firstMatch(payload);

  if (codeMatch == null) {
    debugPrint('Invalid message: leading code not found.');

    return ParsedUSPData(code: '0', users: []);
  }

  final code = codeMatch.group(1)!;
  final windowStart = int.tryParse(code) ?? 0;

  payload = payload.substring(codeMatch.end);

  debugPrint('Code: $code');
  debugPrint('Payload: $payload');

  final users = <PanelUserDataReader>[];
  final chunks = payload.split(RegExp(r',,{1}'));

  for (final rawChunk in chunks) {
    if (users.length >= 5) {
      debugPrint('Maximum of five users reached.');
      break;
    }

    final chunk = rawChunk.trim();

    if (chunk.isEmpty) {
      continue;
    }

    // Preserve empty values when splitting.
    final parts = chunk.split(',').map((value) => value.trim()).toList();

    debugPrint('Record candidate: $parts');

    if (parts.length != 4) {
      debugPrint(
        'Ambiguous record skipped. '
        'Expected 4 fields, got ${parts.length}: $chunk',
      );
      continue;
    }

    final name = parts[0];
    final mobile = parts[1];

    final userRole = parts[2].isEmpty ? 0 : int.tryParse(parts[2]) ?? 0;

    final receiverGroup = parts[3].isEmpty ? 0 : int.tryParse(parts[3]) ?? 0;

    users.add(
      PanelUserDataReader(
        name: name,
        mobile: mobile,
        userRole: userRole,
        receiverGroup: receiverGroup,
        panelCode: windowStart + users.length,
      ),
    );

    debugPrint(
      'Parsed user: '
      'name="$name", '
      'mobile="$mobile", '
      'role=$userRole, '
      'group=$receiverGroup',
    );
  }

  debugPrint(
    '=== [parseUSPData] Finished. '
    'Code: $code, Users: ${users.length} ===',
  );

  return ParsedUSPData(code: code, users: users);
}
