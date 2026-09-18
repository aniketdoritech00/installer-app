import 'dart:io';
import 'package:di_cqur/db/db_helper/helper.dart';
import 'package:di_cqur/utils/app_confirmation_popup.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class ExportDatabasePage extends StatefulWidget {
  const ExportDatabasePage({super.key});

  @override
  State<ExportDatabasePage> createState() => _ExportDatabasePageState();
}

class _ExportDatabasePageState extends State<ExportDatabasePage> {
  bool _isExporting = false;
  String _status = "";

  Future<void> _exportDatabase() async {
    setState(() {
      _isExporting = true;
      _status = "Starting export...";
    });

    try {
      final db = await AppDatabase.instance.database;

      //  Get all tables
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table'",
      );

      Directory exportDir = Directory(
        "/storage/emulated/0/Download/db_exports",
      );

      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }

      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }

      for (var table in tables) {
        final tableName = table['name'].toString();

        // Skip system tables
        if (tableName == "android_metadata" || tableName == "sqlite_sequence")
          continue;

        setState(() => _status = "Exporting $tableName...");

        final data = await db.query(tableName);

        if (data.isEmpty) continue;

        // headers
        final headers = data.first.keys.toList();

        // rows
        final rows = data.map((row) => row.values.toList()).toList();

        final csvData = [headers, ...rows];

        // Move CPU intensive CSV conversion to isolate
        final csv = await compute(_convertToCSVIsolate, csvData);

        final file = File("${exportDir.path}/$tableName.csv");

        await file.writeAsString(csv);
      }

      setState(() {
        _status = "Export completed!";
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Exported to ${exportDir.path}")));
    } catch (e) {
      setState(() {
        _status = "Export failed";
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() {
        _isExporting = false;
      });
    }
  }

  static String _convertToCSVIsolate(List<List<dynamic>> data) {
    return data.map((row) => row.map((e) => '"$e"').join(",")).join("\n");
  }

  String convertToCSV(List<List<dynamic>> data) {
    return data.map((row) => row.map((e) => '"$e"').join(",")).join("\n");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Export Database")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            ElevatedButton(
              onPressed: _isExporting
                  ? null
                  : () async {
                      final confirmed = await showAppConfirmationDialog(
                        context: context,
                        title: "Export Database",
                        message:
                            "Are you sure you want to export the full database to CSV files in your Downloads folder?",
                        okText: "Export",
                        icon: Icons.storage_rounded,
                      );

                      if (confirmed == true) {
                        _exportDatabase();
                      }
                    },
              child: const Text("EXPORT FULL DATABASE (CSV)"),
            ),
            const SizedBox(height: 20),

            if (_isExporting) const CircularProgressIndicator(),

            const SizedBox(height: 20),

            Text(_status, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
