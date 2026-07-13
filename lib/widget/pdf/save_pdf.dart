import 'dart:io';
import 'dart:typed_data';

Future<void> savePdf(Uint8List bytes) async {
  final dir = Directory('/storage/emulated/0/Download');
  final file = File('${dir.path}/alert_report.pdf');

  await file.writeAsBytes(bytes);
}
