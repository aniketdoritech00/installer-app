class ZoneFault {
  final int zoneIndex;
  final String type;
  final String description;

  const ZoneFault({
    required this.zoneIndex,
    required this.type,
    required this.description,
  });

  String get statusMessage => [
    'Fault - $type',
    if (description.isNotEmpty) '-> $description',
  ].join(' ');

  static final RegExp _linePattern = RegExp(
    r'^\s*ZONE\s*0*(\d+)\s*:\s*FAULT\s*-\s*(OPEN|SHORT)\s*(?:->\s*(.*))?$',
    caseSensitive: false,
  );

  static List<ZoneFault> parseAll(String body) {
    final faults = <ZoneFault>[];
    for (final line in body.split(RegExp(r'\r?\n'))) {
      final content = line.replaceFirst(
        RegExp(r'^\s*DIGITALS\s+ALERT:?\s*', caseSensitive: false),
        '',
      );
      final match = _linePattern.firstMatch(content);
      if (match == null) continue;

      final zoneIndex = int.tryParse(match.group(1)!);
      if (zoneIndex == null || zoneIndex < 1) continue;

      faults.add(
        ZoneFault(
          zoneIndex: zoneIndex,
          type: match.group(2)!.toUpperCase(),
          description: match.group(3)?.trim() ?? '',
        ),
      );
    }
    return faults;
  }

  static String? typeFromStatusMessage(String? message) {
    if (message == null) return null;
    return RegExp(
      r'\bFAULT\s*-\s*(OPEN|SHORT)\b',
      caseSensitive: false,
    ).firstMatch(message)?.group(1)?.toUpperCase();
  }
}
