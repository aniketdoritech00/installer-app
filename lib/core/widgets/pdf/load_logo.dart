import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:pdf/widgets.dart' as pw;

Future<pw.MemoryImage> loadLogo({String? assetPath}) async {
  final bytes = await rootBundle.load(assetPath ?? AppAssets.digitalLogo);
  return pw.MemoryImage(bytes.buffer.asUint8List());
}
