bool isPanelUserDataMessage(String message) {
  String trimmed = message.trim().toUpperCase();
  // Strip optional "USP" prefix (with or without space)
  if (trimmed.startsWith("USP")) {
    trimmed = trimmed.replaceFirst("USP", "").trim();
  }
  
  final blocks = trimmed.split('%').where((b) => b.trim().isNotEmpty).toList();
  if (blocks.isEmpty) return false;

  // First block: <code>,<name>,<mobile>,<num>,<num>
  // Sometimes it might only have 4 parts if the code is missing or prefixed differently,
  // but standard panel response is 5 parts for the first block.
  final first = blocks.first.split(',');
  if (first.length < 4) return false;

  // Validate numeric fields in the first block
  // If length is 5, parts[3] and parts[4] are the numeric fields.
  // If length is 4, parts[2] and parts[3] are the numeric fields.
  if (first.length == 5) {
    if (!_validId(first[0])) return false;
    if (!_validNum(first[3]) || !_validNum(first[4])) return false;
  } else if (first.length == 4) {
    if (!_validNum(first[2]) || !_validNum(first[3])) return false;
  } else {
    return false;
  }

  // Remaining blocks: <name>,<mobile>,<num>,<num>
  for (var i = 1; i < blocks.length; i++) {
    final parts = blocks[i].split(',');
    if (parts.length < 4) return false;
    // Last two parts are always the numeric fields
    if (!_validNum(parts[parts.length - 2]) || !_validNum(parts[parts.length - 1])) {
      return false;
    }
  }

  return true;
}
bool _validId(String s) {
  final v = s.trim();
  // Allow 1 to 3 digits for ID (usually 2, e.g. 00-49)
  return v.isEmpty || RegExp(r'^\d{1,3}$').hasMatch(v);
}
// bool _validId(String s) {
//   final v = s.trim();
//   return v.isEmpty || RegExp(r'^0\d$').hasMatch(v);
// }

bool _validNum(String s) {
  final v = s.trim();
  // Allowed values for role and receiver group: 0-6 (expanded from 0-4)
  return v.isEmpty || RegExp(r'^[0-6]$').hasMatch(v);
}

// bool isPanelUserDataMessage(String message) {
//   final parts = message.trim().split(',');
//
//   // Must contain exactly 5 fields
//   if (parts.length != 5) return false;
//
//   final id = parts[0].trim();
//   final num1 = parts[3].trim();
//   final num2 = parts[4].trim();
//
//   // Blank allowed for all fields
//   final validId = id.isEmpty || RegExp(r'^0\d$').hasMatch(id);
//   final validNum1 = num1.isEmpty || RegExp(r'^[0-4]$').hasMatch(num1);
//   final validNum2 = num2.isEmpty || RegExp(r'^[0-4]$').hasMatch(num2);
//
//   return validId && validNum1 && validNum2;
// }