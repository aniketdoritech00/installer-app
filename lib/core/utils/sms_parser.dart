import 'package:di_cqur/data/models/device_status_model.dart';

class SmsParser {
  SmsParser._();

  /// Parses a raw SMS body (DIGITALS panel response) into a [DeviceStatus].
  ///
  /// Supports multi-line key:value format produced by the alarm panel:
  ///   Mains Power: Yes / Battery: Charging / Signal: Strong / Silence: Off / Hooter: Normal / Wired Zone: \n NNNN ...
  static DeviceStatus parseSmsResponse(
    int userId,
    String phoneNo,
    String body,
  ) {
    final upperBody = body.toUpperCase().trim();

    // Reset messages update Hooter only; other health values remain unchanged.
    if (upperBody.contains('SYSTEM RESET')) {
      return DeviceStatus(
        userId: userId,
        phoneNo: phoneNo,
        mainsPower: '',
        solarPower: '',
        battery: '',
        signal: '',
        systemStatus: '',
        silenceStatus: '',
        hooterStatus: 'Normal',
        hooterStatusReportedAt: DateTime.now().toIso8601String(),
        fireSystem: '',
        wiredZone: '',
        rfZone: '',
        wiredStatus: '',
        rfStatus: '',
        wiredAlarm: '',
        rfAlarm: '',
        extAlarm: '',
        receivedAt: DateTime.now().toIso8601String(),
      );
    }

    final lines = body.split('\n');

    final Map<String, String> data = {
      'mains power': '',
      'solar power': '',
      'battery': '',
      'signal': '',
      'system': '',
      'silence': '',
      'hooter': '',
      'fire system': '',
      'wired zone': '',
      'rf zone': '',
      'wired status': '',
      'rf status': '',
      'wired alarm': '',
      'rf alarm': '',
      'ext alarm': '',
    };

    final hooterMatch = RegExp(
      r'\b(?:OPEN)?HOOTER\s*:?\s*(?:->\s*)?(OPEN|CLOSE|CLOSED|NORMAL|ON|OFF)\b',
      caseSensitive: false,
    ).firstMatch(body);
    final openHooterMatch = RegExp(
      r'\bOPEN\s+HOOTER\b',
      caseSensitive: false,
    ).hasMatch(body);

    for (int i = 0; i < lines.length; i++) {
      var line = lines[i].trim();
      if (line.isEmpty) continue;

      String key = '';
      String value = '';

      if (line.contains(':')) {
        final parts = line.split(':');
        key = parts[0].trim().toLowerCase();
        value = parts.length > 1 ? parts.sublist(1).join(':').trim() : '';

        // Handle multi-line value where key ends in ':' and value is on the next line
        if (value.isEmpty && i + 1 < lines.length) {
          final nextLine = lines[i + 1].trim();
          if (!nextLine.contains(':') && nextLine.isNotEmpty) {
            value = nextLine;
            i++; // Consume next line
          }
        }
      } else {
        continue;
      }

      if (key.contains('mains')) {
        data['mains power'] = value;
      } else if (key.contains('solar')) {
        data['solar power'] = value;
      } else if (key.contains('battery')) {
        data['battery'] = value;
      } else if (key.contains('signal')) {
        data['signal'] = value;
      } else if (key.contains('fire') && key.contains('system')) {
        data['fire system'] = value;
      } else if (key == 'system') {
        final upper = value.toUpperCase();
        if (upper.contains('DISARMED') || upper.contains('DISARM')) {
          data['system'] = 'DISARMED';
        } else if (upper.contains('ARMED') || upper.contains('ARM')) {
          data['system'] = 'ARMED';
        } else {
          data['system'] = value;
        }
      } else if (key == 'silence' || key.contains('silence')) {
        data['silence'] = value;
      } else if (key == 'hooter' || key.contains('hooter')) {
        data['hooter'] = value;
      } else if (key.contains('wired') && key.contains('zone')) {
        data['wired zone'] = value;
      } else if (key.contains('rf') && key.contains('zone')) {
        data['rf zone'] = value;
      } else if (key.contains('wired') && key.contains('status')) {
        data['wired status'] = value;
      } else if (key.contains('rf') && key.contains('status')) {
        data['rf status'] = value;
      } else if (key.contains('wired') && key.contains('alarm')) {
        data['wired alarm'] = value;
      } else if (key.contains('rf') && key.contains('alarm')) {
        data['rf alarm'] = value;
      } else if (key.contains('ext') && key.contains('alarm')) {
        data['ext alarm'] = value;
      }
    }

    if (hooterMatch != null) {
      data['hooter'] = hooterMatch.group(1)!;
    } else if (openHooterMatch) {
      data['hooter'] = 'Open';
    }

    var systemVal = data['system'] ?? '';
    var wiredS = data['wired status'] ?? '';
    var rfS = data['rf status'] ?? '';

    // Fallback: "system" may contain comma-separated Wired/RF sub-statuses
    if (wiredS.isEmpty && rfS.isEmpty && systemVal.isNotEmpty) {
      for (var p in systemVal.split(',')) {
        final up = p.trim().toUpperCase();
        if (up.contains('WIRED')) {
          wiredS = p
              .trim()
              .replaceFirst(RegExp(r'WIRED', caseSensitive: false), '')
              .replaceFirst(':', '')
              .trim();
        } else if (up.contains('RF')) {
          rfS = p
              .trim()
              .replaceFirst(RegExp(r'RF', caseSensitive: false), '')
              .replaceFirst(':', '')
              .trim();
        }
      }
    }

    return DeviceStatus(
      userId: userId,
      phoneNo: phoneNo,
      mainsPower: data['mains power'] ?? '',
      solarPower: data['solar power'] ?? '',
      battery: data['battery'] ?? '',
      signal: data['signal'] ?? '',
      systemStatus: systemVal,
      silenceStatus: data['silence'] ?? '',
      hooterStatus: data['hooter'] ?? '',
      fireSystem: data['fire system'] ?? '',
      wiredZone: data['wired zone'] ?? '',
      rfZone: data['rf zone'] ?? '',
      wiredStatus: wiredS,
      rfStatus: rfS,
      wiredAlarm: data['wired alarm'] ?? '',
      rfAlarm: data['rf alarm'] ?? '',
      extAlarm: data['ext alarm'] ?? '',
      receivedAt: DateTime.now().toIso8601String(),
    );
  }
}
