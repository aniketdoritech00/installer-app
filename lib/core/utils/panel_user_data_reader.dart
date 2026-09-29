import 'package:flutter/material.dart';
import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';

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
    debugPrint("=== [PanelUserDataReader] toModel() Called ===");
    debugPrint("Mapping values -> "
        "Name: $name,"
        "Mobile: $mobile, "
        "RoleIndex: $userRole, "
        "Group: $receiverGroup, "
        "Sim: $simNumber");

    final List<String> userRoles = [
      "DISABLE",
      "ADMIN",
      "ONLY_ARM",
      "ONLY_DISARM",
      "ARM_DISARM",
    ];

    String resolvedRole;
    if (userRole >= 0 && userRole < userRoles.length) {
      resolvedRole = userRoles[userRole];
      debugPrint("Role Index $userRole successfully mapped to: $resolvedRole");
    } else {
      resolvedRole = "UNKNOWN";
      debugPrint("Warning: Role Index $userRole is out of bounds. Defaulting to: UNKNOWN");
    }

    final model = PanelUserModel(
      panelSimNumber: simNumber,
      name: name,
      panelCode: panelCode, // now holds ABSOLUTE index (0-49), not raw window code
      phoneNo: mobile,
      userType: resolvedRole,
      userTypeIndex: userRole,
      receiverGroup: receiverGroup.toString(),
      createdAt: DateTime.now().toIso8601String(),
    );

    debugPrint("Successfully created PanelUserModel instance.");
    return model;
  }
}

class ParsedUSPData {
  final String code;
  final List<PanelUserDataReader> users;

  ParsedUSPData({required this.code, required this.users});
}

/// Parses a GET-command SMS response.
/// The panel returns a SLIDING WINDOW of 5 users starting at `code`:
/// code "01" -> absolute users [1,2,3,4,5], code "02" -> [2,3,4,5,6], etc.
/// (This differs from the SAVE protocol, which uses non-overlapping
/// blocks of 5: code "01" -> users [5,6,7,8,9].)
ParsedUSPData parseUSPData(String input) {
  debugPrint("=== [parseUSPData] Started ===");

  input = input.trim();
  // Strip optional "USP " prefix if present at the start
  if (input.toUpperCase().startsWith("USP ")) {
    input = input.substring(4).trim();
  }
  debugPrint("Raw input payload (Trimmed): '$input'");

  String code = "";
  int windowStart = 0;
  int userPosition = 0; // increments per successfully parsed user

  final records = input.split('%');
  debugPrint("Splitting by '%' found ${records.length} raw record segment(s).");

  List<PanelUserDataReader> users = [];

  for (int i = 0; i < records.length; i++) {
    final record = records[i].trim();
    if (record.isEmpty) {
      debugPrint("Record [$i]: Empty segment skipped.");
      continue;
    }

    var parts = record.split(',');
    debugPrint("Record [$i]: '...${record.takeLastIfLong(15)}' split into ${parts.length} parts.");

    // First record carries the code as a leading field — e.g.
    // "02,User,8448990237,0,0" (5 parts instead of 4).
    if (i == 0 && parts.length == 5) {
      code = parts[0].trim();
      windowStart = int.tryParse(code) ?? 0;
      debugPrint("Extracted embedded code from first record: '$code' (window start = $windowStart)");
      parts = parts.sublist(1);
    }

    if (parts.length >= 4) {
      final name = parts[0].trim();
      final mobile = parts[1].trim();
      final rawRole = parts[2].trim();
      final rawGroup = parts[3].trim();

      final userRole = int.tryParse(rawRole);
      final receiverGroup = int.tryParse(rawGroup);

      if (userRole == null) {
        debugPrint("Warning at Record [$i]: Failed to parse userRole '$rawRole' into int. Defaulting to 0.");
      }
      if (receiverGroup == null) {
        debugPrint("Warning at Record [$i]: Failed to parse receiverGroup '$rawGroup' into int. Defaulting to 0.");
      }

      final absoluteIndex = windowStart + userPosition; // <-- key fix

      final parsedUser = PanelUserDataReader(
        name: name,
        mobile: mobile,
        userRole: userRole ?? 0,
        receiverGroup: receiverGroup ?? 0,
        panelCode: absoluteIndex,
      );

      users.add(parsedUser);
      userPosition++;
      debugPrint(" Record [$i] Parsed successfully: Name: '$name', Mobile: '$mobile', Role: ${userRole ?? 0}, AbsoluteIndex: $absoluteIndex");
    } else {
      debugPrint(" Record [$i] Ignored: Invalid payload structure. Expected >= 4 parts, got ${parts.length}");
    }
  }

  debugPrint("=== [parseUSPData] Finished. Parsed total of ${users.length} user record(s) ===");
  return ParsedUSPData(code: code, users: users);
}

extension on String {
  String takeLastIfLong(int n) => length > n ? substring(length - n) : this;
}


// import 'package:flutter/material.dart';
// import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';
// import 'package:flutter/material.dart';
// import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';
//
// class PanelUserDataReader {
//   final String name;
//   final String mobile;
//   final int userRole;
//   final int receiverGroup;
//   final int panelCode;
//
//   PanelUserDataReader({
//     required this.name,
//     required this.mobile,
//     required this.userRole,
//     required this.receiverGroup,
//     required this.panelCode,
//   });
//
//   PanelUserModel toModel(String simNumber) {
//     debugPrint("=== [PanelUserDataReader] toModel() Called ===");
//     debugPrint("Mapping values -> "
//         "Name: $name,"
//         "Mobile: $mobile, "
//         "RoleIndex: $userRole, "
//         "Group: $receiverGroup, "
//         "Sim: $simNumber");
//
//     final List<String> userRoles = [
//       "DISABLE",
//       "ADMIN",
//       "INSTALLER",
//       "RECEIVER",
//     ];
//
//     String resolvedRole;
//     if (userRole >= 0 && userRole < userRoles.length) {
//       resolvedRole = userRoles[userRole];
//       debugPrint("Role Index $userRole successfully mapped to: $resolvedRole");
//     } else {
//       resolvedRole = "UNKNOWN";
//       debugPrint("Warning: Role Index $userRole is out of bounds. Defaulting to: UNKNOWN");
//     }
//
//     final model = PanelUserModel(
//       panelSimNumber: simNumber,
//       name: name,
//       panelCode:   panelCode,
//       phoneNo: mobile,
//       userType: resolvedRole,
//       userTypeIndex: userRole,
//       receiverGroup: receiverGroup.toString(),
//       createdAt: DateTime.now().toIso8601String(),
//     );
//
//     debugPrint("Successfully created PanelUserModel instance.");
//     return model;
//   }
// }
//
// class ParsedUSPData {
//   final String code;
//   final List<PanelUserDataReader> users;
//
//   ParsedUSPData({required this.code, required this.users});
// }
//
// ParsedUSPData parseUSPData(String input) {
//   debugPrint("=== [parseUSPData] Started ===");
//
//   input = input.trim();
//   debugPrint("Raw input payload (Trimmed): '$input'");
//
//   String code = "";
//
//   // 1. Split payload segments
//   final records = input.split('%');
//   debugPrint("Splitting by '%' found ${records.length} raw record segment(s).");
//
//   List<PanelUserDataReader> users = [];
//
//   // 2. Loop through individual records
//   for (int i = 0; i < records.length; i++) {
//     final record = records[i].trim();
//     if (record.isEmpty) {
//       debugPrint("Record [$i]: Empty segment skipped.");
//       continue;
//     }
//
//     var parts = record.split(',');
//     debugPrint("Record [$i]: '...${record.takeLastIfLong(15)}' split into ${parts.length} parts.");
//
//     // First record carries the code as a leading field — e.g.
//     // "02,User,8448990237,0,0" (5 parts instead of 4).
//     if (i == 0 && parts.length == 5) {
//       code = parts[0].trim();
//       debugPrint("Extracted embedded code from first record: '$code'");
//       parts = parts.sublist(1);
//     }
//
//     if (parts.length >= 4) {
//       final name = parts[0].trim();
//       final mobile = parts[1].trim();
//       final rawRole = parts[2].trim();
//       final rawGroup = parts[3].trim();
//
//       final userRole = int.tryParse(rawRole);
//       final receiverGroup = int.tryParse(rawGroup);
//
//       if (userRole == null) {
//         debugPrint("Warning at Record [$i]: Failed to parse userRole '$rawRole' into int. Defaulting to 0.");
//       }
//       if (receiverGroup == null) {
//         debugPrint("Warning at Record [$i]: Failed to parse receiverGroup '$rawGroup' into int. Defaulting to 0.");
//       }
//
//       final parsedUser = PanelUserDataReader(
//         name: name,
//         mobile: mobile,
//         userRole: userRole ?? 0,
//         receiverGroup: receiverGroup ?? 0,
//         panelCode: int.tryParse(code) ?? 0,
//       );
//
//       users.add(parsedUser);
//       debugPrint(" Record [$i] Parsed successfully: Name: '$name', Mobile: '$mobile', Role: ${userRole ?? 0}");
//     } else {
//       debugPrint(" Record [$i] Ignored: Invalid payload structure. Expected >= 4 parts, got ${parts.length}");
//     }
//   }
//
//   debugPrint("=== [parseUSPData] Finished. Parsed total of ${users.length} user record(s) ===");
//   return ParsedUSPData(code: code, users: users);
// }
//
// extension on String {
//   String takeLastIfLong(int n) => length > n ? substring(length - n) : this;
// }
//
