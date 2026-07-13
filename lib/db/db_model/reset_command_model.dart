// class DigitalAlertModel {
//   final String brand;
//   final DateTime dateTime;
//   final String operatorName;
//   final String eventType;
//   final String message;
//   final String rawMessage;
//
//   DigitalAlertModel({
//     required this.brand,
//     required this.dateTime,
//     required this.operatorName,
//     required this.eventType,
//     required this.message,
//     required this.rawMessage,
//   });
//
//   /// Factory method to parse SMS string
//   factory DigitalAlertModel.fromSms(String sms) {
//     final lines = sms.split('\n');
//
//     final brand = lines[0].replaceAll(':', '').trim();
//
//     final dateTimeParts = lines[1].trim().split(' ');
//     final date = dateTimeParts[0].split('.');
//     final time = dateTimeParts[1].split(':');
//
//     final dateTime = DateTime(
//       int.parse(date[2]), // year
//       int.parse(date[1]), // month
//       int.parse(date[0]), // day
//       int.parse(time[0]),
//       int.parse(time[1]),
//       int.parse(time[2]),
//     );
//
//     final thirdLine = lines[2];
//
//     final operatorSplit = thirdLine.split(':');
//     final operatorName = operatorSplit[0].trim();
//
//     final eventSplit = operatorSplit[1].split('->');
//     final eventType = eventSplit[0].trim();
//     final message = eventSplit[1].trim();
//
//     return DigitalAlertModel(
//       brand: brand,
//       dateTime: dateTime,
//       operatorName: operatorName,
//       eventType: eventType,
//       message: message,
//       rawMessage: sms,
//     );
//   }
//
//   @override
//   String toString() {
//     return 'DigitalAlertModel('
//         'brand: $brand, '
//         'dateTime: $dateTime, '
//         'operator: $operatorName, '
//         'eventType: $eventType, '
//         'message: $message'
//         ')';
//   }
// }
//
//
//
//
//
// // String sms = '''
// // DIGITALS ALERT:
// // 11.02.2026 15:08:04
// // Operator00 :Alarm ->System/Sensor Fault
// // ''';
// //
// // final alert = DigitalAlertModel.fromSms(sms);
// //
// // print(alert);
