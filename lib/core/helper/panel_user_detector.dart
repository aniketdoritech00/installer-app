bool isPanelUserDataMessage(String message) {
  String trimmed = message.trim().toUpperCase();
  if (trimmed.startsWith("USP")) {
    trimmed = trimmed.replaceFirst("USP", "").trim();
  }

  final blocks = trimmed.split('%').where((b) => b.trim().isNotEmpty).toList();
  if (blocks.isEmpty) return false;
  final first = blocks.first.split(',');
  if (first.length < 4) return false;
  if (first.length == 5) {
    if (!_validId(first[0])) return false;
    if (!_validNum(first[3]) || !_validNum(first[4])) return false;
  } else if (first.length == 4) {
    if (!_validNum(first[2]) || !_validNum(first[3])) return false;
  } else {
    return false;
  }

  for (var i = 1; i < blocks.length; i++) {
    final parts = blocks[i].split(',');
    if (parts.length < 4) return false;
    if (!_validNum(parts[parts.length - 2]) ||
        !_validNum(parts[parts.length - 1])) {
      return false;
    }
  }

  return true;
}

bool _validId(String s) {
  final v = s.trim();
  return v.isEmpty || RegExp(r'^\d{1,3}$').hasMatch(v);
}

bool _validNum(String s) {
  final v = s.trim();
  return v.isEmpty || RegExp(r'^[0-6]$').hasMatch(v);
}
