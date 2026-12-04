import 'package:material_ui/material_ui.dart';
import 'package:di_cqur/data/models/command_log_model.dart';

enum DateFilterOption { all, today, last7Days, custom }

abstract class CommandLogState {}

class CommandLogInitial extends CommandLogState {}

class CommandLogLoading extends CommandLogState {}

class CommandLogLoaded extends CommandLogState {
  final String? mobileNo;
  final List<CommandLog> allLogs;
  final List<CommandLog> filteredLogs;
  final String searchQuery;
  final DateFilterOption selectedFilter;
  final DateTimeRange? customDateRange;
  final Map<String, String> deviceNameCache;
  final bool isExporting;
  final String? errorMessage;
  final String? successMessage;
  final String? exportFilePath;

  CommandLogLoaded({
    this.mobileNo,
    required this.allLogs,
    required this.filteredLogs,
    this.searchQuery = '',
    this.selectedFilter = DateFilterOption.all,
    this.customDateRange,
    this.deviceNameCache = const {},
    this.isExporting = false,
    this.errorMessage,
    this.successMessage,
    this.exportFilePath,
  });

  CommandLogLoaded copyWith({
    String? mobileNo,
    List<CommandLog>? allLogs,
    List<CommandLog>? filteredLogs,
    String? searchQuery,
    DateFilterOption? selectedFilter,
    DateTimeRange? customDateRange,
    Map<String, String>? deviceNameCache,
    bool? isExporting,
    String? errorMessage,
    String? successMessage,
    String? exportFilePath,
    bool clearMessages = false,
  }) {
    return CommandLogLoaded(
      mobileNo: mobileNo ?? this.mobileNo,
      allLogs: allLogs ?? this.allLogs,
      filteredLogs: filteredLogs ?? this.filteredLogs,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      customDateRange: customDateRange ?? this.customDateRange,
      deviceNameCache: deviceNameCache ?? this.deviceNameCache,
      isExporting: isExporting ?? this.isExporting,
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearMessages
          ? null
          : (successMessage ?? this.successMessage),
      exportFilePath: clearMessages
          ? null
          : (exportFilePath ?? this.exportFilePath),
    );
  }
}

class CommandLogError extends CommandLogState {
  final String message;

  CommandLogError(this.message);
}
