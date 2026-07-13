import 'dart:io';
import 'package:di_cqur/db/db_helper/helper.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';
import 'package:sqflite/sqflite.dart';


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

      Directory exportDir = Directory("/storage/emulated/0/Download/db_exports");

      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }

      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }

      for (var table in tables) {
        final tableName = table['name'].toString();

        // Skip system tables
        if (tableName == "android_metadata" ||
            tableName == "sqlite_sequence") continue;

        setState(() => _status = "Exporting $tableName...");

        final data = await db.query(tableName);

        if (data.isEmpty) continue;

        // headers
        final headers = data.first.keys.toList();

        // rows
        final rows = data.map((row) => row.values.toList()).toList();

        final csvData = [headers, ...rows];

        final csv =  convertToCSV(csvData);

        final file = File("${exportDir.path}/$tableName.csv");

        await file.writeAsString(csv);
      }

      setState(() {
        _status = "Export completed!";
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Exported to ${exportDir.path}")),
      );
    } catch (e) {
      setState(() {
        _status = "Export failed";
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      setState(() {
        _isExporting = false;
      });
    }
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
              onPressed: _isExporting ? null : _exportDatabase,
              child: const Text("EXPORT FULL DATABASE (CSV)"),
            ),
            const SizedBox(height: 20),

            if (_isExporting) const CircularProgressIndicator(),

            const SizedBox(height: 20),

            Text(
              _status,
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}