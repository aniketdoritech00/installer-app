import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

// ============================================================
// COLORS
// ============================================================
final PdfColor kHeaderNavy = PdfColor.fromHex('#15233D');
final PdfColor kHeaderBlue = PdfColor.fromHex('#4A90D9');
final PdfColor kHeaderGrayLn = PdfColor.fromHex('#9AA3AD');
final PdfColor kHeaderGrayTx = PdfColor.fromHex('#5A5A5A');
final PdfColor kLogoBlue = PdfColor.fromHex('#2E7FD1');

// Tune this if you need more/less room. Everything below is sized
// to comfortably fit inside it — fixed height is what keeps the
// MultiPage header layout deterministic (avoids TooManyPagesException).
const double kHeaderHeight = 100;

// ============================================================
// MAIN WIDGET — call this from your pw.MultiPage `header:` callback
// ============================================================
//
// header: (context) => buildReportHeader(
//   logoImage: logoImage,
//   companyName: 'Doritech Security',
//   reportTitle: 'ALERT REPORT',
//   siteBranch: alert.siteName,
//   panelDevice: alert.panelCode,
//   generatedOn: DateTime.now(),
//   generatedBy: currentUser.name,
//   reportType: 'Event / Alarm Log',
//   totalRecords: records.length.toString(),
// ),

pw.Widget buildReportHeader({
  pw.ImageProvider? logoImage,
  String companyName = 'Your Company Name',
  required String reportTitle,
  String reportBadge = 'SYSTEM GENERATED REPORT',
  required String siteBranch,
  required String panelDevice,
  required DateTime generatedOn,
  required String generatedBy,
  required String reportType,
  required String totalRecords,
}) {
  return pw.Container(
    width: double.infinity,
    height: kHeaderHeight,
    margin: const pw.EdgeInsets.only(bottom: 10),
    padding: const pw.EdgeInsets.all(8),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: kHeaderBlue, width: 1.3),
      //borderRadius: pw.BorderRadius.circular(8),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        // ---------- LOGO BLOCK ----------
        pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            // pw.Container(
            //   width: 110,
            //   height: 44,
            //   alignment: pw.Alignment.center,
            //   decoration: pw.BoxDecoration(
            //     color: kLogoBlue,
            //     borderRadius: pw.BorderRadius.circular(4),
            //   ),
            //   child:
            logoImage != null
                ? pw.Image(logoImage, fit: pw.BoxFit.contain, height: 32)
                : pw.Text(
                    'LOGO',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
            //),
            // pw.SizedBox(height: 4),
            // pw.Text(
            //   companyName,
            //   style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5),
            // ),
          ],
        ),

        _vDivider(),

        // ---------- TITLE BLOCK ----------
        pw.Expanded(
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Text(
                reportTitle,
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: kHeaderNavy,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: pw.BoxDecoration(
                  color: kHeaderNavy,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Text(
                  reportBadge,
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 7,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        _vDivider(),

        // ---------- INFO GRID ----------
        pw.Expanded(
          flex: 2,
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: kHeaderBlue, width: 1),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              children: [
                pw.Expanded(
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      _infoCell(
                        icon: _svgPin,
                        label: 'Site / Branch',
                        value: siteBranch,
                        underline: false,
                      ),
                      _vDividerThin(),
                      _infoCell(
                        icon: _svgCalendar,
                        label: 'Generated On',
                        value: _formatDate(generatedOn),
                      ),
                      _vDividerThin(),
                      _infoCell(
                        icon: _svgDoc,
                        label: 'Report Type',
                        value: reportType,
                      ),
                    ],
                  ),
                ),
                pw.Container(height: 1, color: PdfColor.fromHex('#CFD8E3')),
                pw.Expanded(
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      _infoCell(
                        icon: _svgMonitor,
                        label: 'Panel / Device',
                        value: panelDevice,
                        underline: false,
                      ),
                      _vDividerThin(),
                      _infoCell(
                        icon: _svgPerson,
                        label: 'Generated By',
                        value: generatedBy,
                      ),
                      _vDividerThin(),
                      _infoCell(
                        icon: _svgList,
                        label: 'Total Records',
                        value: totalRecords,
                        underline: false,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

// ============================================================
// HELPERS
// ============================================================

String _formatDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}

pw.Widget _vDivider() {
  return pw.Container(
    width: 1.2,
    margin: const pw.EdgeInsets.symmetric(horizontal: 10),
    color: kHeaderBlue,
  );
}

pw.Widget _vDividerThin() {
  return pw.Container(width: 1, color: PdfColor.fromHex('#CFD8E3'));
}

pw.Widget _infoCell({
  required String icon,
  required String label,
  required String value,
  bool underline = false,
}) {
  return pw.Expanded(
    child: pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 0),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Row(
            children: [
              pw.SvgImage(svg: icon, width: 11, height: 11),
              pw.SizedBox(width: 5),
              pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  color: kHeaderNavy,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 1),
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 16),
            child: underline
                ? pw.Container(
                    //padding: const pw.EdgeInsets.only(bottom: .5),
                    decoration: pw.BoxDecoration(
                      border: pw.Border(
                        bottom: pw.BorderSide(color: kHeaderGrayLn, width: 0.6),
                      ),
                    ),
                    child: pw.Text(
                      value,
                      style: pw.TextStyle(
                        fontSize: 7.5,
                        color: PdfColors.black,
                      ),
                      maxLines: 1,
                      overflow: pw.TextOverflow.clip,
                    ),
                  )
                : pw.Text(
                    value,
                    style: pw.TextStyle(fontSize: 7.5, color: kHeaderGrayTx),
                    maxLines: 1,
                    overflow: pw.TextOverflow.clip,
                  ),
          ),
        ],
      ),
    ),
  );
}

// ============================================================
// ICONS (inline SVG, navy #15233D)
// ============================================================

const String _svgPin = '''
<svg viewBox="0 0 28 38" xmlns="http://www.w3.org/2000/svg">
  <path d="M14,0 C6.3,0 0,6.3 0,14 C0,24.5 14,38 14,38 C14,38 28,24.5 28,14 C28,6.3 21.7,0 14,0 Z" fill="#15233D"/>
  <circle cx="14" cy="14" r="6" fill="#ffffff"/>
</svg>
''';

const String _svgCalendar = '''
<svg viewBox="0 0 26 28" xmlns="http://www.w3.org/2000/svg">
  <rect x="0" y="6" width="26" height="22" rx="2" fill="none" stroke="#15233D" stroke-width="2.5"/>
  <line x1="0" y1="13" x2="26" y2="13" stroke="#15233D" stroke-width="2.5"/>
  <rect x="5" y="0" width="3" height="9" fill="#15233D"/>
  <rect x="18" y="0" width="3" height="9" fill="#15233D"/>
  <circle cx="7" cy="20" r="1.8" fill="#15233D"/>
  <circle cx="13" cy="20" r="1.8" fill="#15233D"/>
  <circle cx="19" cy="20" r="1.8" fill="#15233D"/>
</svg>
''';

const String _svgDoc = '''
<svg viewBox="0 0 27 32" xmlns="http://www.w3.org/2000/svg">
  <path d="M3,0 H18 L27,9 V32 H3 Z" fill="none" stroke="#15233D" stroke-width="2.5"/>
  <path d="M18,0 V9 H27" fill="none" stroke="#15233D" stroke-width="2.5"/>
  <line x1="7" y1="17" x2="22" y2="17" stroke="#15233D" stroke-width="2"/>
  <line x1="7" y1="22" x2="22" y2="22" stroke="#15233D" stroke-width="2"/>
  <line x1="7" y1="27" x2="17" y2="27" stroke="#15233D" stroke-width="2"/>
</svg>
''';

const String _svgMonitor = '''
<svg viewBox="0 0 30 27" xmlns="http://www.w3.org/2000/svg">
  <rect x="0" y="0" width="30" height="20" rx="2" fill="none" stroke="#15233D" stroke-width="2.5"/>
  <rect x="11" y="20" width="8" height="5" fill="#15233D"/>
  <rect x="6" y="25" width="18" height="2.5" fill="#15233D"/>
  <polygon points="11,6 11,14 19,10" fill="#15233D"/>
</svg>
''';

const String _svgPerson = '''
<svg viewBox="-3 0 28 33" xmlns="http://www.w3.org/2000/svg">
  <circle cx="11" cy="9" r="9" fill="#15233D"/>
  <path d="M-3,33 C-3,18 25,18 25,33 Z" fill="#15233D"/>
</svg>
''';

const String _svgList = '''
<svg viewBox="0 0 28 30" xmlns="http://www.w3.org/2000/svg">
  <rect x="0" y="0" width="28" height="30" rx="3" fill="none" stroke="#15233D" stroke-width="2.5"/>
  <line x1="6" y1="8" x2="22" y2="8" stroke="#15233D" stroke-width="2"/>
  <line x1="6" y1="15" x2="22" y2="15" stroke="#15233D" stroke-width="2"/>
  <line x1="6" y1="22" x2="22" y2="22" stroke="#15233D" stroke-width="2"/>
</svg>
''';

//
// import 'package:pdf/pdf.dart';
// import 'package:pdf/widgets.dart' as pw;
//
// // ============================================================
// // COLORS
// // ============================================================
// final PdfColor kHeaderNavy   = PdfColor.fromHex('#15233D');
// final PdfColor kHeaderBlue   = PdfColor.fromHex('#4A90D9');
// final PdfColor kHeaderGrayLn = PdfColor.fromHex('#9AA3AD');
// final PdfColor kHeaderGrayTx = PdfColor.fromHex('#5A5A5A');
// final PdfColor kLogoBlue     = PdfColor.fromHex('#2E7FD1');
//
// // ============================================================
// // MAIN WIDGET — call this from your pw.MultiPage `header:` callback
// // ============================================================
// //
// // Example:
// //
// // pdf.addPage(
// //   pw.MultiPage(
// //     pageFormat: PdfPageFormat.a4.portrait,
// //     margin: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 10),
// //     header: (context) => buildReportHeader(
// //       logoImage: companyLogo,            // pw.MemoryImage, optional
// //       companyName: 'Doritech Security',
// //       reportTitle: 'ALERT REPORT',
// //       siteBranch: alert.siteName,
// //       panelDevice: alert.panelCode,
// //       generatedOn: DateTime.now(),
// //       generatedBy: currentUser.name,
// //       reportType: 'Event / Alarm Log',
// //       totalRecords: records.length.toString(),
// //     ),
// //     build: (context) => [ ... ],
// //   ),
// // );
//
// pw.Widget buildReportHeader({
//   pw.ImageProvider? logoImage,
//   String companyName = 'Your Company Name',
//   required String reportTitle,
//   String reportBadge = 'SYSTEM GENERATED REPORT',
//   required String siteBranch,
//   required String panelDevice,
//   required DateTime generatedOn,
//   required String generatedBy,
//   required String reportType,
//   required String totalRecords,
// }) {
//   return pw.Container(
//     margin: const pw.EdgeInsets.only(bottom: 10),
//     padding: const pw.EdgeInsets.all(10),
//     decoration: pw.BoxDecoration(
//       border: pw.Border.all(color: kHeaderBlue, width: 1.3),
//       borderRadius: pw.BorderRadius.circular(8),
//     ),
//     child: pw.Row(
//       crossAxisAlignment: pw.CrossAxisAlignment.stretch,
//       children: [
//         // ---------- LOGO BLOCK ----------
//         pw.Column(
//           mainAxisAlignment: pw.MainAxisAlignment.center,
//           children: [
//             pw.Container(
//               width: 120,
//               height: 50,
//               alignment: pw.Alignment.center,
//               decoration: pw.BoxDecoration(
//                 color: kLogoBlue,
//                 borderRadius: pw.BorderRadius.circular(4),
//               ),
//               child: logoImage != null
//                   ? pw.Image (logoImage, fit: pw.BoxFit.contain, height: 36)
//                   : pw.Text(
//                 'LOGO',
//                 style: pw.TextStyle(
//                   color: PdfColors.white,
//                   fontWeight: pw.FontWeight.bold,
//                   fontSize: 18,
//                 ),
//               ),
//             ),
//             pw.SizedBox(height: 5),
//             pw.Text(
//               companyName,
//               style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
//             ),
//           ],
//         ),
//
//         _vDivider(),
//
//         // ---------- TITLE BLOCK ----------
//         pw.Expanded(
//           child: pw.Column(
//             mainAxisAlignment: pw.MainAxisAlignment.center,
//             children: [
//               pw.Text(
//                 reportTitle,
//                 style: pw.TextStyle(
//                   fontSize: 20,
//                   fontWeight: pw.FontWeight.bold,
//                   color: kHeaderNavy,
//                 ),
//               ),
//               pw.SizedBox(height: 6),
//               pw.Container(
//                 padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//                 decoration: pw.BoxDecoration(
//                   color: kHeaderNavy,
//                   borderRadius: pw.BorderRadius.circular(10),
//                 ),
//                 child: pw.Text(
//                   reportBadge,
//                   style: pw.TextStyle(
//                     color: PdfColors.white,
//                     fontSize: 8,
//                     fontWeight: pw.FontWeight.bold,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//
//         _vDivider(),
//
//         // ---------- INFO GRID ----------
//         pw.Expanded(
//           flex: 2,
//           child: pw.Container(
//             decoration: pw.BoxDecoration(
//               border: pw.Border.all(color: kHeaderBlue, width: 1),
//               borderRadius: pw.BorderRadius.circular(8),
//             ),
//             child: pw.Column(
//               children: [
//                 pw.Row(
//                   crossAxisAlignment: pw.CrossAxisAlignment.stretch,
//                   children: [
//                     _infoCell(
//                       icon: _svgPin,
//                       label: 'Site / Branch',
//                       value: siteBranch,
//                       underline: true,
//                     ),
//                     _vDividerThin(),
//                     _infoCell(
//                       icon: _svgCalendar,
//                       label: 'Generated On',
//                       value: _formatDate(generatedOn),
//                     ),
//                     _vDividerThin(),
//                     _infoCell(
//                       icon: _svgDoc,
//                       label: 'Report Type',
//                       value: reportType,
//                     ),
//                   ],
//                 ),
//                 pw.Container(height: 1, color: PdfColor.fromHex('#CFD8E3')),
//                 pw.Row(
//                   crossAxisAlignment: pw.CrossAxisAlignment.stretch,
//                   children: [
//                     _infoCell(
//                       icon: _svgMonitor,
//                       label: 'Panel / Device',
//                       value: panelDevice,
//                       underline: true,
//                     ),
//                     _vDividerThin(),
//                     _infoCell(
//                       icon: _svgPerson,
//                       label: 'Generated By',
//                       value: generatedBy,
//                     ),
//                     _vDividerThin(),
//                     _infoCell(
//                       icon: _svgList,
//                       label: 'Total Records',
//                       value: totalRecords,
//                       underline: true,
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ],
//     ),
//   );
// }
//
// // ============================================================
// // HELPERS
// // ============================================================
//
// String _formatDate(DateTime d) {
//   String two(int n) => n.toString().padLeft(2, '0');
//   return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
// }
//
// pw.Widget _vDivider() {
//   return pw.Container(
//     width: 1.2,
//     margin: const pw.EdgeInsets.symmetric(horizontal: 12),
//     color: kHeaderBlue,
//   );
// }
//
// pw.Widget _vDividerThin() {
//   return pw.Container(
//     width: 1,
//     color: PdfColor.fromHex('#CFD8E3'),
//   );
// }
//
// pw.Widget _infoCell({
//   required String icon,
//   required String label,
//   required String value,
//   bool underline = false,
// }) {
//   return pw.Expanded(
//     child: pw.Padding(
//       padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//       child: pw.Column(
//         crossAxisAlignment: pw.CrossAxisAlignment.start,
//         mainAxisAlignment: pw.MainAxisAlignment.center,
//         children: [
//           pw.Row(
//             children: [
//               pw.SvgImage(svg: icon, width: 13, height: 13),
//               pw.SizedBox(width: 6),
//               pw.Text(
//                 label,
//                 style: pw.TextStyle(
//                   fontSize: 9.5,
//                   fontWeight: pw.FontWeight.bold,
//                   color: kHeaderNavy,
//                 ),
//               ),
//             ],
//           ),
//           pw.SizedBox(height: 3),
//           pw.Padding(
//             padding: const pw.EdgeInsets.only(left: 19),
//             child: underline
//                 ? pw.Container(
//               padding: const pw.EdgeInsets.only(bottom: 2),
//               decoration: pw.BoxDecoration(
//                 border: pw.Border(
//                   bottom: pw.BorderSide(color: kHeaderGrayLn, width: 0.75),
//                 ),
//               ),
//               child: pw.Text(
//                 value,
//                 style: pw.TextStyle(fontSize: 9, color: PdfColors.black),
//               ),
//             )
//                 : pw.Text(
//               value,
//               style: pw.TextStyle(fontSize: 8.5, color: kHeaderGrayTx),
//             ),
//           ),
//         ],
//       ),
//     ),
//   );
// }
//
// // ============================================================
// // ICONS (inline SVG, navy #15233D — drawn to match the reference banner)
// // ============================================================
//
// const String _svgPin = '''
// <svg viewBox="0 0 28 38" xmlns="http://www.w3.org/2000/svg">
//   <path d="M14,0 C6.3,0 0,6.3 0,14 C0,24.5 14,38 14,38 C14,38 28,24.5 28,14 C28,6.3 21.7,0 14,0 Z" fill="#15233D"/>
//   <circle cx="14" cy="14" r="6" fill="#ffffff"/>
// </svg>
// ''';
//
// const String _svgCalendar = '''
// <svg viewBox="0 0 26 28" xmlns="http://www.w3.org/2000/svg">
//   <rect x="0" y="6" width="26" height="22" rx="2" fill="none" stroke="#15233D" stroke-width="2.5"/>
//   <line x1="0" y1="13" x2="26" y2="13" stroke="#15233D" stroke-width="2.5"/>
//   <rect x="5" y="0" width="3" height="9" fill="#15233D"/>
//   <rect x="18" y="0" width="3" height="9" fill="#15233D"/>
//   <circle cx="7" cy="20" r="1.8" fill="#15233D"/>
//   <circle cx="13" cy="20" r="1.8" fill="#15233D"/>
//   <circle cx="19" cy="20" r="1.8" fill="#15233D"/>
// </svg>
// ''';
//
// const String _svgDoc = '''
// <svg viewBox="0 0 27 32" xmlns="http://www.w3.org/2000/svg">
//   <path d="M3,0 H18 L27,9 V32 H3 Z" fill="none" stroke="#15233D" stroke-width="2.5"/>
//   <path d="M18,0 V9 H27" fill="none" stroke="#15233D" stroke-width="2.5"/>
//   <line x1="7" y1="17" x2="22" y2="17" stroke="#15233D" stroke-width="2"/>
//   <line x1="7" y1="22" x2="22" y2="22" stroke="#15233D" stroke-width="2"/>
//   <line x1="7" y1="27" x2="17" y2="27" stroke="#15233D" stroke-width="2"/>
// </svg>
// ''';
//
// const String _svgMonitor = '''
// <svg viewBox="0 0 30 27" xmlns="http://www.w3.org/2000/svg">
//   <rect x="0" y="0" width="30" height="20" rx="2" fill="none" stroke="#15233D" stroke-width="2.5"/>
//   <rect x="11" y="20" width="8" height="5" fill="#15233D"/>
//   <rect x="6" y="25" width="18" height="2.5" fill="#15233D"/>
//   <polygon points="11,6 11,14 19,10" fill="#15233D"/>
// </svg>
// ''';
//
// const String _svgPerson = '''
// <svg viewBox="-3 0 28 33" xmlns="http://www.w3.org/2000/svg">
//   <circle cx="11" cy="9" r="9" fill="#15233D"/>
//   <path d="M-3,33 C-3,18 25,18 25,33 Z" fill="#15233D"/>
// </svg>
// ''';
//
// const String _svgList = '''
// <svg viewBox="0 0 28 30" xmlns="http://www.w3.org/2000/svg">
//   <rect x="0" y="0" width="28" height="30" rx="3" fill="none" stroke="#15233D" stroke-width="2.5"/>
//   <line x1="6" y1="8" x2="22" y2="8" stroke="#15233D" stroke-width="2"/>
//   <line x1="6" y1="15" x2="22" y2="15" stroke="#15233D" stroke-width="2"/>
//   <line x1="6" y1="22" x2="22" y2="22" stroke="#15233D" stroke-width="2"/>
// </svg>
// ''';
