import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

Future<pw.MemoryImage> loadLogo() async {
  final bytes = await rootBundle.load('assets/logo/Digitals-logo.jpeg');
  return pw.MemoryImage(bytes.buffer.asUint8List());
}