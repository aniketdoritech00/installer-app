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

  factory DigitalAlertModel.parse(String raw, String phone) {
    final lines = raw.trim().split('\n');

    // ALERT TYPE is now fixed string
    final alertType = 'DIGITALS ALERT';

    // DATE & TIME
    final dateTimeString = lines.isNotEmpty ? lines[0].trim() : '';
    DateTime dateTime = DateTime.now();
    if (dateTimeString.isNotEmpty) {
      try {
        final parts = dateTimeString.split(' ');
        if (parts.length >= 2) {
          final dateParts = parts[0].split('.');
          final timeParts = parts[1].split(':');
          if (dateParts.length == 3 && timeParts.length >= 2) {
            dateTime = DateTime(
              int.parse(dateParts[2]),
              int.parse(dateParts[1]),
              int.parse(dateParts[0]),
              int.parse(timeParts[0]),
              int.parse(timeParts[1]),
              timeParts.length > 2 ? int.parse(timeParts[2]) : 0,
            );
          }
        }
      } catch (_) {
        dateTime = DateTime.now();
      }
    }

    // EVENT LINE (line 1)
    final eventLine = lines.length > 1 ? lines[1].trim() : '';
    String operator = '';
    String eventType = '';
    String message = '';

    if (eventLine.isNotEmpty) {
      final colonParts = eventLine.split(':');
      operator = colonParts.isNotEmpty ? colonParts[0].trim() : '';
      if (colonParts.length > 1) {
        final arrowParts = colonParts[1].split('->');
        eventType = arrowParts.isNotEmpty ? arrowParts[0].trim() : '';
        message = arrowParts.length > 1 ? arrowParts[1].trim() : '';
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
