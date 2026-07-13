import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../widget/pdf/load_logo.dart';
import '../widget/pdf/pdf_header.dart';
import '../widget/pdf/save_share_bottomsheet.dart';

class AlertReportModel {
  final String site;
  final String siteContactNo;
  final String product;
  final String alertTime;
  final String resolveTime;
  final String resolution;
  final String status;
  final String deviceDetails;

  AlertReportModel({
    required this.site,
    required this.siteContactNo,
    required this.product,
    required this.alertTime,
    required this.resolveTime,
    required this.resolution,
    required this.status,
    required this.deviceDetails,
  });
}

Future<void> generatePdf(
  BuildContext context,
  List<AlertReportModel> reports,
) async {
  final logoImage = await loadLogo();
  final pdf = pw.Document();

  // Load banner image
  final banner = await rootBundle.load('assets/banner/report_pdf_banner.png');
  final bannerBytes = banner.buffer.asUint8List();
  //final bannerImage = pw.MemoryImage(bannerBytes);

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.portrait,
      margin: const pw.EdgeInsets.symmetric(horizontal: 30, vertical: 20),
      // header: (_) => pw.Container(
      //   alignment: pw.Alignment.topCenter,
      //   height: 50,
      //   width: double.infinity,
      //   //width: PdfPageFormat.a4.portrait.availableWidth,
      //   // margin: const pw.EdgeInsets.only(bottom: 10),
      //   child: pw.Image(bannerImage, fit: pw.BoxFit.fitWidth),
      // ),
      header: (context) => buildReportHeader(
        logoImage: logoImage, // pw.MemoryImage, optional
        companyName: 'Doritech Security',
        reportTitle: 'REPORT LOGS',
        siteBranch: "Digitals",
        panelDevice: "Guard NG (IP)",
        generatedOn: DateTime.now(),
        generatedBy: "Tester",
        reportType: 'Alert Logs',
        totalRecords: "15",
      ),
      // header: (context) => pw.Container(
      //   height: 80,
      //   width: double.infinity,
      //   margin: const pw.EdgeInsets.only(bottom: 10),
      //   child: pw.Image(bannerImage, fit: pw.BoxFit.cover),
      // ),
      build: (context) => [
        // // Header Banner
        // pw.Container(
        //   height: 100,
        //   width: double.infinity,
        //   child: pw.Image(
        //     bannerImage,
        //     fit: pw.BoxFit.cover,
        //   ),
        // ),
        //
        // pw.SizedBox(height: 20),
        // pw.Align(
        //   alignment: pw.Alignment.center,
        //   child: pw.Text(
        //     "Alert Report",
        //     style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
        //   ),
        // ),
        //
        // pw.SizedBox(height: 15),

        // Table
        pw.TableHelper.fromTextArray(
          border: pw.TableBorder.all(),

          columnWidths: {
            0: const pw.FixedColumnWidth(35), // Sr.No
            1: const pw.FlexColumnWidth(2), // Site
            2: const pw.FixedColumnWidth(85), // Site Contact No.
            3: const pw.FlexColumnWidth(2), // Product
            4: const pw.FixedColumnWidth(60), // Alert Time
            5: const pw.FixedColumnWidth(70), // Resolve Time
            6: const pw.FlexColumnWidth(3), // Resolution
            7: const pw.FixedColumnWidth(50), // Status
            8: const pw.FlexColumnWidth(2), // Device Details
          },

          headerStyle: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 9,
          ),

          cellStyle: const pw.TextStyle(fontSize: 8),

          cellAlignment: pw.Alignment.center,

          headerDecoration: pw.BoxDecoration(color: PdfColors.grey300),

          headers: [
            'Sr.No',
            'Site',
            'Site Contact No.',
            'Product',
            'Alert Time',
            'Resolve Time',
            'Resolution',
            'Status',
            'Device Details',
          ],

          data: List.generate(reports.length, (index) {
            final item = reports[index];

            return [
              '${index + 1}',
              item.site,
              item.siteContactNo,
              item.product,
              item.alertTime,
              item.resolveTime,
              item.resolution,
              item.status,
              item.deviceDetails,
            ];
          }),
        ),
        // pw.TableHelper.fromTextArray(
        //   border: pw.TableBorder.all(),
        //   headerStyle: pw.TextStyle(
        //     fontWeight: pw.FontWeight.bold,
        //     fontSize: 9,
        //   ),
        //   cellStyle: const pw.TextStyle(fontSize: 8),
        //   cellAlignment: pw.Alignment.center,
        //   headerDecoration: pw.BoxDecoration(color: PdfColors.grey300),
        //   headers: [
        //     'Sr.No',
        //     'Site',
        //     'Site Contact No.',
        //     'Product',
        //     'Alert Time',
        //     'Resolve Time',
        //     'Resolution',
        //     'Status',
        //     'Device Details',
        //   ],
        //   data: List.generate(reports.length, (index) {
        //     final item = reports[index];
        //     return [
        //       '${index + 1}',
        //       item.site,
        //       item.siteContactNo,
        //       item.product,
        //       item.alertTime,
        //       item.resolveTime,
        //       item.resolution,
        //       item.status,
        //       item.deviceDetails,
        //     ];
        //   }),
        // ),
      ],
    ),
  );
  final Uint8List bytes = await pdf.save();
  showPdfOptionsSheet(context, bytes);
  // await Printing.layoutPdf(
  //   onLayout: (PdfPageFormat format) async => pdf.save(),
  // );
}
