class ZoneFault {
  final int zoneIndex;
  final String? label;
  final String type;
  final String description;

  const ZoneFault({
    required this.zoneIndex,
    this.label,
    required this.type,
    required this.description,
  });

  String get statusMessage => [
    'Fault - $type',
    if (description.isNotEmpty) '-> $description',
  ].join(' ');

  static final RegExp _linePattern = RegExp(
    r'^\s*(?:ZONE\s*0*(\d+)|([^:]+))\s*:\s*FAULT\s*-\s*(OPEN|SHORT|ISOLATE)\s*(?:->\s*(.*))?$',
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

      final zoneIndex = int.tryParse(match.group(1) ?? '') ?? 0;
      final label = match.group(2)?.trim();
      if (zoneIndex < 1 && (label == null || label.isEmpty)) continue;

      faults.add(
        ZoneFault(
          zoneIndex: zoneIndex,
          label: label,
          type: match.group(3)!.toUpperCase(),
          description: match.group(4)?.trim() ?? '',
        ),
      );
    }
    return faults;
  }

  static List<ZoneFault> parseStatusMessages(
    int zoneIndex,
    String? message, {
    String? label,
  }) {
    if (message == null || message.trim().isEmpty) return const [];
    final faults = <ZoneFault>[];
    final pattern = RegExp(
      r'FAULT\s*-\s*(OPEN|SHORT|ISOLATE)\b(?:\s*->\s*([^\r\n]*))?',
      caseSensitive: false,
    );
    for (final match in pattern.allMatches(message)) {
      final type = match.group(1)?.toUpperCase();
      if (type == null || faults.any((fault) => fault.type == type)) continue;
      faults.add(
        ZoneFault(
          zoneIndex: zoneIndex,
          label: label,
          type: type,
          description: match.group(2)?.trim() ?? '',
        ),
      );
    }
    return faults;
  }

  static String? typeFromStatusMessage(String? message) {
    final faults = parseStatusMessages(0, message);
    if (faults.isEmpty) return null;
    return faults.map((fault) => fault.type).join('/');
  }
}
