import 'dart:io';

import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/command_logs/repositories/command_log_repository.dart';
import 'command_log_state.dart';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:di_cqur/data/models/command_log_model.dart';
import 'package:di_cqur/core/services/permission_service.dart';

class CommandLogCubit extends Cubit<CommandLogState> {
  CommandLogCubit() : super(CommandLogInitial());

  final CommandLogRepository repo = CommandLogRepository();

  static const String _excelSheetName = 'Command Logs';
  static const String _unknownDevice = 'Unknown';
  static const String _defaultSiteName = 'Site';

  Future<void> loadLogs({String? mobileNo}) async {
    emit(CommandLogLoading());

    try {
      final results = await Future.wait([
        repo.getAll(tableName: CommandLogRepository.actionTable),
        repo.getAll(tableName: CommandLogRepository.commandTable),
      ]);

      final actionLogs = results[0];
      final commandLogs = results[1];

      final allLogs = <CommandLog>[...actionLogs, ...commandLogs];

      // Latest logs first.
      allLogs.sort(
        (a, b) => _parseDate(b.sentAt).compareTo(_parseDate(a.sentAt)),
      );

      final filteredLogs = _applyFiltersInternal(allLogs, mobileNo: mobileNo);

      emit(
        CommandLogLoaded(
          mobileNo: mobileNo,
          allLogs: allLogs,
          filteredLogs: filteredLogs,
        ),
      );

      // Load device names after UI is already available.
      await _preloadDeviceNames(allLogs);
    } catch (e, stackTrace) {
      debugPrint('CommandLogCubit.loadLogs error: $e');
      debugPrintStack(stackTrace: stackTrace);

      emit(CommandLogError('Failed to load command logs: ${e.toString()}'));
    }
  }

  void updateSearchQuery(String query, {String? mobileNo}) {
    final current = _currentLoadedState;
    if (current == null) return;

    final normalizedQuery = query.trim();

    final filteredLogs = _applyFiltersInternal(
      current.allLogs,
      mobileNo: mobileNo ?? current.mobileNo,
      searchQuery: normalizedQuery,
      selectedFilter: current.selectedFilter,
      customDateRange: current.customDateRange,
      cache: current.deviceNameCache,
    );

    emit(
      current.copyWith(
        searchQuery: normalizedQuery,
        filteredLogs: filteredLogs,
      ),
    );
  }

  void updateFilter(
    DateFilterOption filter, {
    String? mobileNo,
    DateTimeRange? customRange,
  }) {
    final current = _currentLoadedState;
    if (current == null) return;

    final selectedRange = filter == DateFilterOption.custom
        ? customRange ?? current.customDateRange
        : null;

    final filteredLogs = _applyFiltersInternal(
      current.allLogs,
      mobileNo: mobileNo ?? current.mobileNo,
      searchQuery: current.searchQuery,
      selectedFilter: filter,
      customDateRange: selectedRange,
      cache: current.deviceNameCache,
    );

    emit(
      current.copyWith(
        selectedFilter: filter,
        customDateRange: selectedRange,
        filteredLogs: filteredLogs,
      ),
    );
  }

  Future<void> selectCustomDateRange(
    BuildContext context,
    String mobileNo,
  ) async {
    final current = _currentLoadedState;
    if (current == null) return;

    final now = DateTime.now();

    final initialRange =
        current.customDateRange ??
        DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: initialRange,
      builder: (context, child) {
        final theme = Theme.of(context);

        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: theme.colorScheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null) return;

    updateFilter(
      DateFilterOption.custom,
      mobileNo: mobileNo,
      customRange: picked,
    );
  }

  Future<void> _preloadDeviceNames(List<CommandLog> logs) async {
    final current = _currentLoadedState;
    if (current == null || logs.isEmpty) return;

    final uniquePhones = logs
        .map((log) => log.phoneNo.trim())
        .where((phone) => phone.isNotEmpty)
        .toSet();

    final missingPhones = uniquePhones
        .where((phone) => !current.deviceNameCache.containsKey(phone))
        .toList();

    if (missingPhones.isEmpty) return;

    try {
      final results = await Future.wait(
        missingPhones.map((phone) async {
          try {
            final name = await SiteRepository.getDeviceNameByPhone(phone);
            if (name != null && name.trim().isNotEmpty) {
              return MapEntry(phone, name.trim());
            }
            return MapEntry(phone, phone);
          } catch (e) {
            debugPrint('Failed to get device name for $phone: $e');
            return MapEntry(phone, phone);
          }
        }),
      );

      final newCache = Map<String, String>.from(current.deviceNameCache);

      for (final entry in results) {
        newCache[entry.key] = entry.value;
        final cleaned = AppUtils.cleanPhoneNumber(entry.key);
        if (cleaned.isNotEmpty) {
          newCache[cleaned] = entry.value;
        }
      }

      if (isClosed) return;

      final latest = _currentLoadedState;
      if (latest == null) return;

      final filteredLogs = _applyFiltersInternal(
        latest.allLogs,
        mobileNo: latest.mobileNo,
        searchQuery: latest.searchQuery,
        selectedFilter: latest.selectedFilter,
        customDateRange: latest.customDateRange,
        cache: newCache,
      );

      emit(
        latest.copyWith(deviceNameCache: newCache, filteredLogs: filteredLogs),
      );
    } catch (e, stackTrace) {
      debugPrint('CommandLogCubit._preloadDeviceNames error: $e');
      debugPrintStack(stackTrace: stackTrace);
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
    final current = _currentLoadedState;

    final query = (searchQuery ?? current?.searchQuery ?? '')
        .trim()
        .toLowerCase();

    final filter =
        selectedFilter ?? current?.selectedFilter ?? DateFilterOption.all;

    final range = customDateRange ?? current?.customDateRange;

    final deviceCache = cache ?? current?.deviceNameCache ?? <String, String>{};

    final effectiveMobile = mobileNo ?? current?.mobileNo;

    final normalizedMobile = _normalizeMobile(effectiveMobile);

    return rawLogs.where((log) {
      if (normalizedMobile.isNotEmpty) {
        final logMobile = _normalizeMobile(log.phoneNo);

        if (logMobile != normalizedMobile) {
          return false;
        }
      }

      if (query.isNotEmpty) {
        final phone = log.phoneNo.trim();
        final cleanedPhone = AppUtils.cleanPhoneNumber(phone);
        final deviceName = deviceCache[phone] ??
            deviceCache[cleanedPhone] ??
            deviceCache[log.phoneNo] ??
            '';

        final searchableText = [
          log.command,
          log.phoneNo,
          deviceName,
          log.status,
        ].join(' ').toLowerCase();

        if (!searchableText.contains(query)) {
          return false;
        }
      }

      return _matchesDateFilter(log.sentAt, filter, range);
    }).toList();
  }

  bool _matchesDateFilter(
    String sentAt,
    DateFilterOption filter,
    DateTimeRange? customRange,
  ) {
    if (filter == DateFilterOption.all) {
      return true;
    }

    final logDate = _tryParseDate(sentAt);

    if (logDate == null) {
      return true;
    }

    final now = DateTime.now();

    switch (filter) {
      case DateFilterOption.today:
        final startOfToday = DateTime(now.year, now.month, now.day);
        final startOfTomorrow = startOfToday.add(const Duration(days: 1));
        return !logDate.isBefore(startOfToday) &&
            logDate.isBefore(startOfTomorrow);

      case DateFilterOption.last7Days:
        final startDate = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(const Duration(days: 6));

        final endDate = DateTime(
          now.year,
          now.month,
          now.day,
        ).add(const Duration(days: 1));

        return !logDate.isBefore(startDate) && logDate.isBefore(endDate);

      case DateFilterOption.custom:
        if (customRange == null) {
          return true;
        }

        final start = DateTime(
          customRange.start.year,
          customRange.start.month,
          customRange.start.day,
        );

        final endExclusive = DateTime(
          customRange.end.year,
          customRange.end.month,
          customRange.end.day,
        ).add(const Duration(days: 1));

        return !logDate.isBefore(start) && logDate.isBefore(endExclusive);

      case DateFilterOption.all:
        return true;
    }
  }

  Future<void> exportToExcel(String mobileNo) async {
    final current = _currentLoadedState;
    if (current == null) return;

    final logs = List<CommandLog>.from(current.filteredLogs);

    if (logs.isEmpty) {
      emit(current.copyWith(errorMessage: 'No logs available to export.'));
      return;
    }

    final hasPermission = await _requestStoragePermission();

    if (!hasPermission) {
      emit(
        current.copyWith(
          errorMessage: 'Storage permission is required to save the file.',
        ),
      );
      return;
    }

    emit(
      current.copyWith(
        isExporting: true,
        errorMessage: null,
        successMessage: null,
      ),
    );

    try {
      final exportRows = logs.map((log) {
        final phone = log.phoneNo.trim();
        final cleanedPhone = AppUtils.cleanPhoneNumber(phone);
        final deviceName = current.deviceNameCache[phone] ??
            current.deviceNameCache[cleanedPhone] ??
            current.deviceNameCache[log.phoneNo] ??
            (log.phoneNo.isNotEmpty ? log.phoneNo : 'Panel');

        return <String, String>{
          'dateTime': log.sentAt,
          'deviceName': deviceName,
          'phoneNumber': AppUtils.formatMobileNumber(log.phoneNo),
          'command': log.command,
          'status': log.status,
        };
      }).toList();

      final fileBytes = await compute(_generateExcelBytes, exportRows);

      if (fileBytes == null || fileBytes.isEmpty) {
        throw Exception('Excel file could not be generated.');
      }

      final filePath = await _getExportFilePath(
        mobileNo: mobileNo,
        deviceName: _getDeviceName(mobileNo, current.deviceNameCache),
      );

      final file = File(filePath);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(fileBytes, flush: true);

      if (isClosed) return;

      final latest = _currentLoadedState;
      if (latest == null) return;

      emit(
        latest.copyWith(
          isExporting: false,
          successMessage: 'Excel file saved successfully.',
          exportFilePath: filePath,
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('CommandLogCubit.exportToExcel error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (isClosed) return;

      final latest = _currentLoadedState;

      if (latest != null) {
        emit(
          latest.copyWith(
            isExporting: false,
            errorMessage: 'Failed to export Excel: ${e.toString()}',
          ),
        );
      }
    }
  }

  Future<bool> _requestStoragePermission() async {
    if (!Platform.isAndroid) {
      return true;
    }

    try {
      final sdk = await PermissionService().getAndroidSdk();
      if (sdk >= 33) {
        return true;
      }

      var status = await Permission.storage.status;
      if (status.isGranted) {
        return true;
      }

      if (status.isDenied) {
        status = await Permission.storage.request();
      }

      if (status.isGranted) {
        return true;
      }

      if (status.isPermanentlyDenied) {
        await openAppSettings();
      }

      return false;
    } catch (e) {
      debugPrint('Storage permission error: $e');
      return false;
    }
  }

  Future<String> _getExportFilePath({
    required String mobileNo,
    required String deviceName,
  }) async {
    final timestamp = DateFormat('dd_MMM_yyyy_HHmm').format(DateTime.now());
    final cleanPhone = _normalizeMobile(mobileNo);
    final cleanDeviceName = _sanitizeFileName(deviceName);

    final fileName =
        'CommandLog_${cleanDeviceName}_'
        '${cleanPhone.isEmpty ? 'Unknown' : cleanPhone}_'
        '$timestamp.xlsx';

    if (Platform.isAndroid) {
      final downloadDirectory = Directory('/storage/emulated/0/Download');
      return '${downloadDirectory.path}/$fileName';
    }

    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/$fileName';
  }

  static List<int>? _generateExcelBytes(List<Map<String, String>> rows) {
    final excel = Excel.createExcel();
    excel.rename('Sheet1', _excelSheetName);
    final sheet = excel[_excelSheetName];

    const headers = [
      'Date & Time',
      'Device Name',
      'Phone Number',
      'Command',
      'Status',
    ];

    sheet.appendRow(headers.map((header) => TextCellValue(header)).toList());

    for (final row in rows) {
      sheet.appendRow([
        TextCellValue(row['dateTime'] ?? ''),
        TextCellValue(row['deviceName'] ?? _unknownDevice),
        TextCellValue(row['phoneNumber'] ?? ''),
        TextCellValue(row['command'] ?? ''),
        TextCellValue(row['status'] ?? ''),
      ]);
    }

    for (var column = 0; column < headers.length; column++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 0),
      );

      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#E2E8F0'),
      );
    }

    return excel.save();
  }

  Future<void> openExportedFile(String? path) async {
    if (path == null || path.trim().isEmpty) {
      return;
    }

    try {
      final result = await OpenFile.open(path);
      debugPrint('Open file result: ${result.type} - ${result.message}');
    } catch (e) {
      debugPrint('Open exported file error: $e');
    } finally {
      clearMessages();
    }
  }

  void clearMessages() {
    final current = _currentLoadedState;
    if (current == null) return;
    emit(current.copyWith(clearMessages: true));
  }

  Future<void> addLog(CommandLog log, {bool isAction = true}) async {
    try {
      final tableName = isAction
          ? CommandLogRepository.actionTable
          : CommandLogRepository.commandTable;

      await repo.insert(log, tableName: tableName);

      final current = _currentLoadedState;
      if (current == null) return;

      final currentMobile = _normalizeMobile(current.mobileNo);
      final newMobile = _normalizeMobile(log.phoneNo);

      if (currentMobile.isEmpty || currentMobile == newMobile) {
        await loadLogs(mobileNo: current.mobileNo);
      }
    } catch (e, stackTrace) {
      debugPrint('CommandLogCubit.addLog error: $e');
      debugPrintStack(stackTrace: stackTrace);

      final current = _currentLoadedState;
      if (current != null) {
        emit(current.copyWith(errorMessage: 'Failed to add command log.'));
      }
    }
  }

  Future<void> clearLogs() async {
    try {
      await Future.wait([
        repo.clear(tableName: CommandLogRepository.actionTable),
        repo.clear(tableName: CommandLogRepository.commandTable),
      ]);

      final current = _currentLoadedState;
      if (current != null) {
        emit(
          current.copyWith(
            allLogs: const [],
            filteredLogs: const [],
            deviceNameCache: const {},
          ),
        );
      } else {
        emit(CommandLogLoaded(allLogs: const [], filteredLogs: const []));
      }
    } catch (e, stackTrace) {
      debugPrint('CommandLogCubit.clearLogs error: $e');
      debugPrintStack(stackTrace: stackTrace);

      final current = _currentLoadedState;
      if (current != null) {
        emit(current.copyWith(errorMessage: 'Failed to clear command logs.'));
      }
    }
  }

  CommandLogLoaded? get _currentLoadedState {
    final current = state;
    if (current is CommandLogLoaded) {
      return current;
    }
    return null;
  }

  static String _normalizeMobile(String? mobile) {
    if (mobile == null || mobile.trim().isEmpty) {
      return '';
    }
    return AppUtils.formatMobileNumber(mobile.trim());
  }

  static DateTime _parseDate(String value) {
    return _tryParseDate(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  static DateTime? _tryParseDate(String value) {
    try {
      return DateTime.parse(value).toLocal();
    } catch (_) {
      return null;
    }
  }

  static String _getDeviceName(String mobileNo, Map<String, String> cache) {
    final normalizedMobile = _normalizeMobile(mobileNo);
    final exact = cache[mobileNo];

    if (exact != null && exact.isNotEmpty) {
      return exact;
    }

    for (final entry in cache.entries) {
      if (_normalizeMobile(entry.key) == normalizedMobile) {
        return entry.value;
      }
    }

    return _defaultSiteName;
  }

  static String _sanitizeFileName(String value) {
    if (value.trim().isEmpty) {
      return _defaultSiteName;
    }
    return value.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_').trim();
  }
}
