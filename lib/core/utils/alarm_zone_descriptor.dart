class AlarmZoneDescriptor {
  final String label;
  final int? zoneIndex;
  final int? externalZoneIndex;

  const AlarmZoneDescriptor({
    required this.label,
    required this.zoneIndex,
    required this.externalZoneIndex,
  });

  bool get isExternal => externalZoneIndex != null;

  static AlarmZoneDescriptor? parseStoredAlert({
    required String operator,
    required String eventType,
    required String message,
  }) {
    final storedText = '$operator $eventType $message';

    final externalLabel = RegExp(
      r'\bEXTZONE\s*0*(\d+)\b',
      caseSensitive: false,
    ).firstMatch(storedText);
    if (externalLabel != null) {
      final externalIndex = int.tryParse(externalLabel.group(1)!);
      if (externalIndex == null) return null;
      return AlarmZoneDescriptor(
        label: 'Zone${externalLabel.group(1)}',
        zoneIndex: null,
        externalZoneIndex: externalIndex,
      );
    }

    final externalPair = RegExp(
      r'\bEXT\s+(\d+)\s*/\s*(\d+)\b',
      caseSensitive: false,
    ).firstMatch(storedText);
    final telemetryPair = RegExp(
      r'\bEXT\.?\s*ZONE\s*:?\s*(\d+)\s*/\s*(\d+)\b',
      caseSensitive: false,
    ).firstMatch(storedText);
    final pair = externalPair ?? telemetryPair;
    if (pair != null) {
      final zoneIndex = int.tryParse(pair.group(1)!);
      final externalIndex = int.tryParse(pair.group(2)!);
      if (zoneIndex == null || externalIndex == null) return null;
      return AlarmZoneDescriptor(
        label: 'Zone $zoneIndex',
        zoneIndex: zoneIndex,
        externalZoneIndex: externalIndex,
      );
    }

    final storedExternalZone = RegExp(
      r'\bEXTERNAL\s+ZONE\s*:?\s*(\d+)\b',
      caseSensitive: false,
    ).firstMatch(storedText);
    if (storedExternalZone == null) return null;

    final zoneIndexMatch = RegExp(
      r'\bZONE\s*0*(\d+)\b',
      caseSensitive: false,
    ).firstMatch(operator);
    final zoneIndex = zoneIndexMatch == null
        ? null
        : int.tryParse(zoneIndexMatch.group(1)!);
    final externalIndex = int.tryParse(storedExternalZone.group(1)!);
    if (externalIndex == null) return null;
    return AlarmZoneDescriptor(
      label: zoneIndex == null ? 'Zone$externalIndex' : 'Zone $zoneIndex',
      zoneIndex: zoneIndex,
      externalZoneIndex: externalIndex,
    );
  }

  static AlarmZoneDescriptor? parse(String body) {
    final lines = body
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where(
          (line) =>
              line.isNotEmpty &&
              !RegExp(
                r'^DIGITALS\s+ALERT:?$',
                caseSensitive: false,
              ).hasMatch(line),
        )
        .toList();

    String? eventLine;
    for (final line in lines) {
      if (line.toUpperCase().contains('ALARM')) {
        eventLine = line;
        break;
      }
    }
    if (eventLine == null) return null;

    final extZoneMatch = RegExp(
      r'^EXTZONE\s*(\d+)\s*:',
      caseSensitive: false,
    ).firstMatch(eventLine);
    if (extZoneMatch != null) {
      final externalIndex = int.tryParse(extZoneMatch.group(1)!);
      if (externalIndex == null) return null;
      return AlarmZoneDescriptor(
        label: 'Zone${extZoneMatch.group(1)}',
        zoneIndex: null,
        externalZoneIndex: externalIndex,
      );
    }

    final externalPairMatch = RegExp(
      r'^EXT\s+(\d+)\s*/\s*(\d+)\s*:',
      caseSensitive: false,
    ).firstMatch(eventLine);
    if (externalPairMatch != null) {
      final zoneIndex = int.tryParse(externalPairMatch.group(1)!);
      final externalIndex = int.tryParse(externalPairMatch.group(2)!);
      if (zoneIndex == null || externalIndex == null) return null;
      return AlarmZoneDescriptor(
        label: 'Zone $zoneIndex',
        zoneIndex: zoneIndex,
        externalZoneIndex: externalIndex,
      );
    }

    final systemExternalPair = RegExp(
      r'^SYSTEM\b.*\bALARM\b.*\bEXT\.?\s*ZONE\s*:?\s*(\d+)\s*/\s*(\d+)',
      caseSensitive: false,
    ).firstMatch(eventLine);
    if (systemExternalPair != null) {
      final zoneIndex = int.tryParse(systemExternalPair.group(1)!);
      final externalIndex = int.tryParse(systemExternalPair.group(2)!);
      if (zoneIndex == null || externalIndex == null) return null;
      return AlarmZoneDescriptor(
        label: 'Zone $zoneIndex',
        zoneIndex: zoneIndex,
        externalZoneIndex: externalIndex,
      );
    }

    final labelMatch = RegExp(
      r'^(.+?)\s*:\s*ALARM\b',
      caseSensitive: false,
    ).firstMatch(eventLine);
    final label = labelMatch?.group(1)?.trim();
    if (label == null || label.isEmpty) return null;

    final zoneIndex = RegExp(
      r'^ZONE\s*0*(\d+)$',
      caseSensitive: false,
    ).firstMatch(label);
    return AlarmZoneDescriptor(
      label: label,
      zoneIndex: zoneIndex == null ? null : int.tryParse(zoneIndex.group(1)!),
      externalZoneIndex: null,
    );
  }
}
