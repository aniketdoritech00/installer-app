import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../db/db_model/command_log_model.dart';
import '../../../repository/create_command_log.dart';
import '../../../repository/site_repo.dart';
import '../../../service/permission_service.dart';

part 'command_log_state.dart';

class CommandLogCubit extends Cubit<CommandLogState> {
  final CommandLogRepository repo = CommandLogRepository();

  CommandLogCubit() : super(CommandLogInitial());

  Future<void> loadLogs({String? mobileNo}) async {
    emit(CommandLogLoading());
    try {
      final logs = await repo.getAll();
      final loadedState = CommandLogLoaded(
        allLogs: logs,
        filteredLogs: _applyFiltersInternal(logs, mobileNo: mobileNo),
      );
      emit(loadedState);
      _preloadDeviceNames(logs);
    } catch (e) {
      emit(CommandLogError(e.toString()));
    }
  }

  void updateSearchQuery(String query, {String? mobileNo}) {
    if (state is CommandLogLoaded) {
      final s = state as CommandLogLoaded;
      final newFiltered = _applyFiltersInternal(
        s.allLogs,
        mobileNo: mobileNo,
        searchQuery: query,
        selectedFilter: s.selectedFilter,
        customDateRange: s.customDateRange,
        cache: s.deviceNameCache,
      );
      emit(s.copyWith(searchQuery: query, filteredLogs: newFiltered));
    }
  }

  void updateFilter(
    DateFilterOption filter, {
    String? mobileNo,
    DateTimeRange? customRange,
  }) {
    if (state is CommandLogLoaded) {
      final s = state as CommandLogLoaded;
      final newFiltered = _applyFiltersInternal(
        s.allLogs,
        mobileNo: mobileNo,
        searchQuery: s.searchQuery,
        selectedFilter: filter,
        customDateRange: customRange ?? s.customDateRange,
        cache: s.deviceNameCache,
      );
      emit(
        s.copyWith(
          selectedFilter: filter,
          customDateRange: customRange ?? s.customDateRange,
          filteredLogs: newFiltered,
        ),
      );
    }
  }

  Future<void> selectCustomDateRange(
      BuildContext context, String mobileNo) async {
    if (state is! CommandLogLoaded) return;
    final s = state as CommandLogLoaded;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: s.customDateRange ??
          DateTimeRange(
            start: DateTime.now().subtract(const Duration(days: 7)),
            end: DateTime.now(),
          ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: Theme.of(context).colorScheme.primary,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      updateFilter(
        DateFilterOption.custom,
        mobileNo: mobileNo,
        customRange: picked,
      );
    }
  }

  Future<void> _preloadDeviceNames(List<CommandLog> logs) async {
    if (state is! CommandLogLoaded) return;
    final s = state as CommandLogLoaded;

    final uniquePhones = logs.map((e) => e.phoneNo).toSet();
    final Map<String, String> newCache = Map.from(s.deviceNameCache);

    bool changed = false;
    for (final phone in uniquePhones) {
      if (!newCache.containsKey(phone)) {
        final name = await SiteRepository.getDeviceNameByPhone(phone);
        if (name != null) {
          newCache[phone] = name;
          changed = true;
        }
      }
    }

    if (changed && state is CommandLogLoaded) {
      final current = state as CommandLogLoaded;
      emit(current.copyWith(deviceNameCache: newCache));
      // Re-apply filters because search might depend on device names
      final reFiltered = _applyFiltersInternal(
        current.allLogs,
        searchQuery: current.searchQuery,
        selectedFilter: current.selectedFilter,
        customDateRange: current.customDateRange,
        cache: newCache,
      );
      emit((state as CommandLogLoaded).copyWith(filteredLogs: reFiltered));
    }
  }

  List<CommandLog> _applyFiltersInternal(
    List<CommandLog> rawLogs, {
    String? mobileNo,
    String? searchQuery,
    DateFilterOption? selectedFilter,
    DateTimeRange? customDateRange,
    Map<String, String>? cache,
  }) {
    final sQuery =
        searchQuery ??
        (state is CommandLogLoaded
            ? (state as CommandLogLoaded).searchQuery
            : '');
    final sFilter =
        selectedFilter ??
        (state is CommandLogLoaded
            ? (state as CommandLogLoaded).selectedFilter
            : DateFilterOption.all);
    final cRange =
        customDateRange ??
        (state is CommandLogLoaded
            ? (state as CommandLogLoaded).customDateRange
            : null);
    final currentCache =
        cache ??
        (state is CommandLogLoaded
            ? (state as CommandLogLoaded).deviceNameCache
            : {});

    final targetMobile = mobileNo?.replaceAll(RegExp(r'\D'), '');

    return rawLogs.reversed.where((log) {
      if (targetMobile != null) {
        final logPhone = log.phoneNo.replaceAll(RegExp(r'\D'), '');
        if (logPhone != targetMobile && log.phoneNo != mobileNo) {
          return false;
        }
      }

      // 1. Text Search Filter
      final deviceName = currentCache[log.phoneNo] ?? '';
      final matchesQuery =
          sQuery.isEmpty ||
          log.command.toLowerCase().contains(sQuery.toLowerCase()) ||
          log.phoneNo.contains(sQuery) ||
          deviceName.toLowerCase().contains(sQuery.toLowerCase()) ||
          log.status.toLowerCase().contains(sQuery.toLowerCase());

      if (!matchesQuery) return false;

      // 2. Date Range Filter
      if (sFilter == DateFilterOption.all) return true;

      try {
        final logDate = DateTime.parse(log.sentAt).toLocal();
        final now = DateTime.now();

        switch (sFilter) {
          case DateFilterOption.today:
            return logDate.year == now.year &&
                logDate.month == now.month &&
                logDate.day == now.day;

          case DateFilterOption.last7Days:
            final sevenDaysAgo = now.subtract(const Duration(days: 7));
            return logDate.isAfter(sevenDaysAgo);

          case DateFilterOption.custom:
            if (cRange == null) return true;
            final start = DateTime(
              cRange.start.year,
              cRange.start.month,
              cRange.start.day,
            );
            final end = DateTime(
              cRange.end.year,
              cRange.end.month,
              cRange.end.day,
              23,
              59,
              59,
            );
            return logDate.isAfter(start) && logDate.isBefore(end);

          default:
            return true;
        }
      } catch (_) {
        return true;
      }
    }).toList();
  }

  Future<void> exportToExcel(String mobileNo) async {
    if (state is! CommandLogLoaded) return;
    final s = state as CommandLogLoaded;
    final logs = s.filteredLogs;

    if (logs.isEmpty) {
      emit(s.copyWith(errorMessage: 'No logs available to export.'));
      return;
    }

    // Request storage permissions for Android (< 33)
    if (Platform.isAndroid) {
      final sdk = await PermissionService().getAndroidSdk();
      if (sdk < 33) {
        var status = await Permission.storage.status;
        if (status.isDenied) {
          status = await Permission.storage.request();
        }

        if (status.isPermanentlyDenied) {
          emit(
            s.copyWith(
              errorMessage:
                  'Storage permission is required to save the file. Please enable it in settings.',
            ),
          );
          return;
        }
      }
    }

    emit(s.copyWith(isExporting: true));

    try {
      final excel = Excel.createExcel();
      const String sheetName = 'Command Logs';
      excel.rename('Sheet1', sheetName);
      final sheet = excel[sheetName];

      final List<CellValue> headers = [
        TextCellValue('Date & Time'),
        TextCellValue('Device Name'),
        TextCellValue('Phone Number'),
        TextCellValue('Command'),
        TextCellValue('Status'),
        TextCellValue('User ID'),
      ];
      sheet.appendRow(headers);

      for (final log in logs) {
        final deviceName = s.deviceNameCache[log.phoneNo] ?? 'Unknown';
        sheet.appendRow([
          TextCellValue(log.sentAt),
          TextCellValue(deviceName),
          TextCellValue(log.phoneNo),
          TextCellValue(log.command),
          TextCellValue(log.status),
          TextCellValue(log.userId?.toString() ?? 'N/A'),
        ]);
      }

      for (int i = 0; i < headers.length; i++) {
        var cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
        );
        cell.cellStyle = CellStyle(
          bold: true,
          backgroundColorHex: ExcelColor.fromHexString('#E2E8F0'),
          fontFamily: getFontFamily(FontFamily.Arial),
        );
      }

      final timestamp = DateFormat('dd_MMM_yyyy_HHmm').format(DateTime.now());
      final cleanPhone = mobileNo.replaceAll(RegExp(r'\D'), '');
      final siteName = s.deviceNameCache[mobileNo] ?? 'Site';
      final fileName = 'CommandLog_${siteName}_${cleanPhone}_$timestamp.xlsx';

      String? filePath;
      if (Platform.isAndroid) {
        final directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) {
          await directory.create(recursive: true);
        }
        filePath = '${directory.path}/$fileName';
      } else {
        final directory = await getApplicationDocumentsDirectory();
        filePath = '${directory.path}/$fileName';
      }

      final fileBytes = excel.save();

      if (fileBytes != null) {
        final file = File(filePath);
        await file.writeAsBytes(fileBytes);
        emit(
          s.copyWith(
            isExporting: false,
            successMessage: 'File saved to: $filePath',
            exportFilePath: filePath,
          ),
        );
      }
    } catch (e) {
      emit(
        s.copyWith(
          isExporting: false,
          errorMessage: 'Failed to save Excel: $e',
        ),
      );
    }
  }

  Future<void> openExportedFile(String? path) async {
    if (path != null) {
      await OpenFile.open(path);
      clearMessages();
    }
  }

  void clearMessages() {
    if (state is CommandLogLoaded) {
      emit((state as CommandLogLoaded).copyWith(clearMessages: true));
    }
  }

  Future<void> addLog(CommandLog log) async {
    await repo.insert(log);
    loadLogs();
  }

  Future<void> clearLogs() async {
    await repo.clear();
    if (state is CommandLogLoaded) {
      emit((state as CommandLogLoaded).copyWith(allLogs: [], filteredLogs: []));
    } else {
      emit(CommandLogLoaded(allLogs: [], filteredLogs: []));
    }
  }
}
