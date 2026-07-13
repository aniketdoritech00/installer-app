bool isPanelUserDataMessage(String message) {
  final trimmed = message.trim();
  final blocks = trimmed.split('%').where((b) => b.trim().isNotEmpty).toList();
  if (blocks.isEmpty) return false;

  // First block: <code>,<name>,<mobile>,<num>,<num>
  final first = blocks.first.split(',');
  if (first.length != 5) return false;
  if (!_validId(first[0]) || !_validNum(first[3]) || !_validNum(first[4])) {
    return false;
  }

  // Remaining blocks: <name>,<mobile>,<num>,<num>
  for (var i = 1; i < blocks.length; i++) {
    final parts = blocks[i].split(',');
    if (parts.length != 4) return false;
    if (!_validNum(parts[2]) || !_validNum(parts[3])) return false;
  }

  return true;
}
bool _validId(String s) {
  final v = s.trim();
  return v.isEmpty || RegExp(r'^\d{2}$').hasMatch(v);
}
// bool _validId(String s) {
//   final v = s.trim();
//   return v.isEmpty || RegExp(r'^0\d$').hasMatch(v);
// }

bool _validNum(String s) {
  final v = s.trim();
  return v.isEmpty || RegExp(r'^[0-4]$').hasMatch(v);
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