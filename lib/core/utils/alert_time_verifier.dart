import 'package:intl/intl.dart';

enum AlertVerificationStatus {
  verified,
  senderClockMismatch,
  delayedDelivery,
  invalidTimestamp,
}

class AlertVerificationResult {
  final DateTime? alertTimestamp;
  final DateTime trustedCurrentTime;
  final int differenceSeconds;
  final int deliveryDelaySeconds;
  final AlertVerificationStatus status;
  final String details;

  const AlertVerificationResult({
    required this.alertTimestamp,
    required this.trustedCurrentTime,
    required this.differenceSeconds,
    required this.deliveryDelaySeconds,
    required this.status,
    required this.details,
  });

  String get statusDisplay {
    switch (status) {
      case AlertVerificationStatus.verified:
        return 'Alert Verified';
      case AlertVerificationStatus.senderClockMismatch:
        return 'Sender Clock Mismatch (>15s)';
      case AlertVerificationStatus.delayedDelivery:
        return 'Delayed Message Delivery';
      case AlertVerificationStatus.invalidTimestamp:
        return 'Invalid Timestamp Format';
    }
  }
}

class AlertTimeVerifier {
  /// Parses timestamp from SMS or alert payload and compares with trusted current time.
  static AlertVerificationResult verifyAlertTimestamp({
    required String alertPayload,
    required DateTime trustedCurrentTime,
    DateTime? messageReceiptTime,
  }) {
    final receiptTime = messageReceiptTime ?? DateTime.now();
    final parsedAlertTime = _extractAndParseTimestamp(alertPayload);

    if (parsedAlertTime == null) {
      return AlertVerificationResult(
        alertTimestamp: null,
        trustedCurrentTime: trustedCurrentTime,
        differenceSeconds: 0,
        deliveryDelaySeconds: 0,
        status: AlertVerificationStatus.invalidTimestamp,
        details: 'Could not locate or parse valid date-time in alert payload.',
      );
    }

    // Difference between sender alert timestamp and trusted current time
    final differenceSeconds = trustedCurrentTime.difference(parsedAlertTime).inSeconds;
    // Delivery delay: difference between receipt time and alert timestamp
    final deliveryDelaySeconds = receiptTime.difference(parsedAlertTime).inSeconds;

    // Timezone note: Originating alarm panel/device timestamp is assumed to be in local time
    // or UTC depending on panel configuration. Here we compare normalized datetimes.
    AlertVerificationStatus status;
    String details;

    if (differenceSeconds.abs() > 15 && deliveryDelaySeconds.abs() <= 30) {
      status = AlertVerificationStatus.senderClockMismatch;
      details = 'Sender clock differs from trusted time by ${differenceSeconds.abs()} seconds (Sender may have incorrect clock).';
    } else if (deliveryDelaySeconds > 60) {
      status = AlertVerificationStatus.delayedDelivery;
      details = 'Message delivered with delay of $deliveryDelaySeconds seconds (Sender clock is consistent).';
    } else if (differenceSeconds.abs() <= 15) {
      status = AlertVerificationStatus.verified;
      details = 'Alert timestamp matches trusted time within acceptable threshold (${differenceSeconds.abs()}s delta).';
    } else {
      status = AlertVerificationStatus.senderClockMismatch;
      details = 'Sender timestamp delta: ${differenceSeconds}s, Delivery delay: ${deliveryDelaySeconds}s.';
    }

    return AlertVerificationResult(
      alertTimestamp: parsedAlertTime,
      trustedCurrentTime: trustedCurrentTime,
      differenceSeconds: differenceSeconds,
      deliveryDelaySeconds: deliveryDelaySeconds,
      status: status,
      details: details,
    );
  }

  /// Extracts date-time string from alert text (e.g., "19.10.2026 14:49:13" or "19-10-2026 14:49:13")
  static DateTime? _extractAndParseTimestamp(String payload) {
    // Regex for dd.MM.yyyy HH:mm:ss or dd-MM-yyyy HH:mm:ss or yyyy-MM-dd HH:mm:ss
    final regex = RegExp(r'(\d{2}[./-]\d{2}[./-]\d{4}\s+\d{2}:\d{2}:\d{2})|(\d{4}-\d{2}-\d{2}\s+\d{2}:\d{2}:\d{2})');
    final match = regex.firstMatch(payload);
    if (match != null) {
      final dateStr = match.group(0)!;
      return _parseDateString(dateStr);
    }

    // Fallback: try parsing line by line
    final lines = payload.split('\n');
    for (final line in lines) {
      final parsed = _parseDateString(line.trim());
      if (parsed != null) return parsed;
    }

    return null;
  }

  static DateTime? _parseDateString(String str) {
    final formats = [
      'dd.MM.yyyy HH:mm:ss',
      'dd-MM-yyyy HH:mm:ss',
      'dd/MM/yyyy HH:mm:ss',
      'yyyy-MM-dd HH:mm:ss',
    ];

    for (final fmt in formats) {
      try {
        return DateFormat(fmt).parse(str);
      } catch (_) {}
    }
    return null;
  }
}
