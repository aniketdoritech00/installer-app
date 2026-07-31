
bool _validId(String s) {
  final v = s.trim();
  return v.isEmpty || RegExp(r'^\d{2}$').hasMatch(v);
}

bool _validNum(String s) {
  final v = s.trim();
  return v.isEmpty || RegExp(r'^[0-6]$').hasMatch(v);
}

bool isPanelUserDataMessage(String message) {
  String trimmed = message.trim();
  if (trimmed.toUpperCase().startsWith("USP ")) {
    trimmed = trimmed.substring(4).trim();
  }
  
  final blocks = trimmed.split('%').where((b) => b.trim().isNotEmpty).toList();
  if (blocks.isEmpty) {
    print("blocks empty");
    return false;
  }

  final first = blocks.first.split(',');
  if (first.length != 5) {
    print("first length not 5: ${first.length} -> $first");
    return false;
  }
  if (!_validId(first[0])) {
    print("invalid id: ${first[0]}");
    return false;
  }
  if (!_validNum(first[3])) {
    print("invalid num 3: ${first[3]}");
    return false;
  }
  if (!_validNum(first[4])) {
    print("invalid num 4: ${first[4]}");
    return false;
  }

  for (var i = 1; i < blocks.length; i++) {
    final parts = blocks[i].split(',');
    if (parts.length != 4) {
      print("block $i length not 4: ${parts.length} -> $parts");
      return false;
    }
    if (!_validNum(parts[2])) {
      print("block $i invalid num 2: ${parts[2]}");
      return false;
    }
    if (!_validNum(parts[3])) {
      print("block $i invalid num 3: ${parts[3]}");
      return false;
    }
  }

  return true;
}

void main() {
  final message1 = "35,AJAY,8766868686,2,5%RAHUL,8949797646,4,3%RAJU,9868989899,4,1%USER,,0,1%USER,,0,1%";
  print("Message 1: ${isPanelUserDataMessage(message1)}");
  
  final message2 = "45,AJAY,8686835685,1,5%Raju,9768989869,1,1%Rahul,8767697989,1,5%Rakesh,9868989689,1,4%Ramesh,9868989868,1,2%";
  print("Message 2: ${isPanelUserDataMessage(message2)}");
}
