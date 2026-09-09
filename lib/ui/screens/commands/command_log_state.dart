part of 'command_log_cubit.dart';

enum DateFilterOption { all, today, last7Days, custom }

abstract class CommandLogState extends Equatable {
  @override
  List<Object?> get props => [];
}

class CommandLogInitial extends CommandLogState {}

class CommandLogLoading extends CommandLogState {}

class CommandLogLoaded extends CommandLogState {
  final String? mobileNo;
  final List<CommandLog> allLogs;
  final List<CommandLog> filteredLogs;
  final Map<String, String> deviceNameCache;
  final DateFilterOption selectedFilter;
  final DateTimeRange? customDateRange;
  final String searchQuery;
  final bool isExporting;
  final String? errorMessage;
  final String? successMessage;
  final String? exportFilePath;

  CommandLogLoaded({
    this.mobileNo,
    required this.allLogs,
    required this.filteredLogs,
    this.deviceNameCache = const {},
    this.selectedFilter = DateFilterOption.all,
    this.customDateRange,
    this.searchQuery = '',
    this.isExporting = false,
    this.errorMessage,
    this.successMessage,
    this.exportFilePath,
  });

  @override
  List<Object?> get props => [
        mobileNo,
        allLogs,
        filteredLogs,
        deviceNameCache,
        selectedFilter,
        customDateRange,
        searchQuery,
        isExporting,
        errorMessage,
        successMessage,
        exportFilePath,
      ];

  CommandLogLoaded copyWith({
    String? mobileNo,
    List<CommandLog>? allLogs,
    List<CommandLog>? filteredLogs,
    Map<String, String>? deviceNameCache,
    DateFilterOption? selectedFilter,
    DateTimeRange? customDateRange,
    String? searchQuery,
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
      deviceNameCache: deviceNameCache ?? this.deviceNameCache,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      customDateRange: customDateRange ?? this.customDateRange,
      searchQuery: searchQuery ?? this.searchQuery,
      isExporting: isExporting ?? this.isExporting,
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearMessages ? null : (successMessage ?? this.successMessage),
      exportFilePath: clearMessages ? null : (exportFilePath ?? this.exportFilePath),
    );
  }
}

class CommandLogError extends CommandLogState {
  final String message;

  CommandLogError(this.message);

  @override
  List<Object?> get props => [message];
}
