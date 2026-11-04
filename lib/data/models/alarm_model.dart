import 'package:di_cqur/data/models/create_site_model.dart';

class DigitalAlertModel {
  final int? id;
  final String phoneNumber;
  final String alertType;
  final DateTime dateTime;
  final String operator;
  final String eventType;
  final String message;
  final int isAcknowledged;
  final String isRequestReset;

  // 🔹 ADDED: Field to hold the injected Site Master data for the UI
  SiteMasterModel? siteData;

  DigitalAlertModel({
    this.id,
    required this.phoneNumber,
    required this.alertType,
    required this.dateTime,
    required this.operator,
    required this.eventType,
    required this.message,
    this.isAcknowledged = 0,
    this.isRequestReset = '',
    this.siteData, // 🔹 ADDED
  });

  /// Checks if this alert contains blank/empty event details
  bool get isBlank =>
      operator.trim().isEmpty &&
      eventType.trim().isEmpty &&
      message.trim().isEmpty;

  factory DigitalAlertModel.parse(String raw, String phone) {
    // 1. Clean DIGITALS ALERT header if present
    final cleaned = raw
        .replaceAll(RegExp(r'DIGITALS\s+ALERT:?', caseSensitive: false), '')
        .trim();

    final lines = cleaned
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    const alertType = 'DIGITALS ALERT';
    DateTime dateTime = DateTime.now();

    // 2. Extract Date & Time and select the actual alarm event line.
    String? eventLine;
    final dateRegex = RegExp(r'(\d{1,2})[./-](\d{1,2})[./-](\d{2,4})');
    final timeRegex = RegExp(r'(\d{1,2}):(\d{2})(?::(\d{2}))?');

    for (final line in lines) {
      final dateMatch = dateRegex.firstMatch(line);
      final timeMatch = timeRegex.firstMatch(line);

      if (dateMatch != null) {
        try {
          final d = int.parse(dateMatch.group(1)!);
          final m = int.parse(dateMatch.group(2)!);
          String yStr = dateMatch.group(3)!;
          if (yStr.length == 2) yStr = "20$yStr";
          final y = int.parse(yStr);

          int h = 0, min = 0, sec = 0;
          if (timeMatch != null) {
            h = int.parse(timeMatch.group(1)!);
            min = int.parse(timeMatch.group(2)!);
            if (timeMatch.group(3) != null) {
              sec = int.parse(timeMatch.group(3)!);
            }
          }
          dateTime = DateTime(y, m, d, h, min, sec);

          // If this line only contained date and time, don't treat it as the event line
          final withoutDateTime = line
              .replaceAll(dateRegex, '')
              .replaceAll(timeRegex, '')
              .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
              .trim();
          if (withoutDateTime.isEmpty) {
            continue;
          }
        } catch (_) {}
      }

      if (eventLine == null &&
          RegExp(r'\bALARM\b', caseSensitive: false).hasMatch(line)) {
        eventLine = line;
      }
    }

    eventLine ??= lines.isNotEmpty ? lines.last : cleaned;

    String operator = '';
    String eventType = '';
    String message = '';

    if (eventLine.isNotEmpty) {
      final externalTelemetry = RegExp(
        r'\bEXT\.?\s*ZONE\s*:?\s*(\d+)\s*/\s*(\d+)',
        caseSensitive: false,
      ).firstMatch(eventLine);
      if (externalTelemetry != null) {
        operator = 'Zone ${int.parse(externalTelemetry.group(1)!)}';
        eventType = 'ALARM';
        message =
            'External Zone ${int.parse(externalTelemetry.group(2)!)} alarm';
      } else if (eventLine.contains('->')) {
        final arrowIndex = eventLine.indexOf('->');
        final beforeArrow = eventLine.substring(0, arrowIndex).trim();
        final afterArrow = eventLine.substring(arrowIndex + 2).trim();

        final externalPair = RegExp(
          r'^EXT\s+(\d+)\s*/\s*(\d+)$',
          caseSensitive: false,
        ).firstMatch(beforeArrow.substring(0, !beforeArrow.contains(':')
            ? beforeArrow.length
            : beforeArrow.indexOf(':')).trim());
        final externalZone = RegExp(
          r'^EXTZONE\s*(\d+)$',
          caseSensitive: false,
        ).firstMatch(beforeArrow.substring(0, !beforeArrow.contains(':')
            ? beforeArrow.length
            : beforeArrow.indexOf(':')).trim());
        if (externalPair != null) {
          operator = 'Zone ${int.parse(externalPair.group(1)!)}';
          eventType = beforeArrow.contains(':')
              ? beforeArrow.substring(beforeArrow.indexOf(':') + 1).trim()
              : 'ALARM';
          message =
              'External Zone ${int.parse(externalPair.group(2)!)}: $afterArrow';
        } else if (externalZone != null) {
          operator = 'Zone${externalZone.group(1)}';
          eventType = beforeArrow.contains(':')
              ? beforeArrow.substring(beforeArrow.indexOf(':') + 1).trim()
              : 'ALARM';
          message = afterArrow;
        } else if (beforeArrow.contains(':')) {
          final colonIndex = beforeArrow.indexOf(':');
          operator = beforeArrow.substring(0, colonIndex).trim();
          eventType = beforeArrow.substring(colonIndex + 1).trim();
        } else {
          operator = beforeArrow;
          eventType = 'ALARM';
        }
        if (externalPair == null && externalZone == null) {
          message = afterArrow;
        }
      } else if (eventLine.contains(':')) {
        final colonIndex = eventLine.indexOf(':');
        operator = eventLine.substring(0, colonIndex).trim();
        final rest = eventLine.substring(colonIndex + 1).trim();
        eventType = 'ALARM';
        message = rest;
      } else {
        operator = 'Zone';
        eventType = 'ALARM';
        message = eventLine.trim();
      }
    }

    return DigitalAlertModel(
      phoneNumber: phone,
      alertType: alertType,
      dateTime: dateTime,
      operator: operator,
      eventType: eventType,
      message: message,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "phoneNumber": phoneNumber,
      "alertType": alertType,
      "dateTime": dateTime.toIso8601String(),
      "operator": operator,
      "eventType": eventType,
      "message": message,
      "isAcknowledged": 1,
      "is_request_reset": isRequestReset,
    };
  }

  factory DigitalAlertModel.fromMap(Map<String, dynamic> map) {
    return DigitalAlertModel(
      id: map['id'],
      phoneNumber: map['phoneNumber'],
      alertType: map['alertType'],
      dateTime: DateTime.parse(map['dateTime']),
      operator: map['operator'],
      eventType: map['eventType'],
      message: map['message'],
      isAcknowledged: map['isAcknowledged'] ?? 0,
      isRequestReset: map['is_request_reset'] ?? '',
    );
  }

  DigitalAlertModel copyWith({
    int? id,
    String? phoneNumber,
    String? alertType,
    DateTime? dateTime,
    String? operator,
    String? eventType,
    String? message,
    int? isAcknowledged,
    String? isRequestReset,
    SiteMasterModel? siteData,
  }) {
    return DigitalAlertModel(
      id: id ?? this.id,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      alertType: alertType ?? this.alertType,
      dateTime: dateTime ?? this.dateTime,
      operator: operator ?? this.operator,
      eventType: eventType ?? this.eventType,
      message: message ?? this.message,
      isAcknowledged: isAcknowledged ?? this.isAcknowledged,
      isRequestReset: isRequestReset ?? this.isRequestReset,
      siteData: siteData ?? this.siteData,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
  
    return other is DigitalAlertModel &&
      other.id == id &&
      other.phoneNumber == phoneNumber &&
      other.alertType == alertType &&
      other.dateTime == dateTime &&
      other.operator == operator &&
      other.eventType == eventType &&
      other.message == message &&
      other.isAcknowledged == isAcknowledged &&
      other.isRequestReset == isRequestReset &&
      other.siteData == siteData;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      phoneNumber,
      alertType,
      dateTime,
      operator,
      eventType,
      message,
      isAcknowledged,
      isRequestReset,
      siteData,
    );
  }

  @override
  String toString() {
    return 'DigitalAlertModel(id: $id, phone: $phoneNumber, type: $alertType, date: $dateTime, op: $operator, event: $eventType, msg: $message)';
  }
}
