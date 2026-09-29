import 'package:di_cqur/screens/alarms/models/site_alarm_summary.dart';
import 'package:equatable/equatable.dart';

class AlarmDevicesState extends Equatable {
  final bool isLoading;
  final List<SiteAlarmSummary> summaries;
  final String? errorMessage;
  final int totalActiveAlarms;
  final int totalActiveSitesCount;

  const AlarmDevicesState({
    this.isLoading = false,
    this.summaries = const [],
    this.errorMessage,
    this.totalActiveAlarms = 0,
    this.totalActiveSitesCount = 0,
  });

  AlarmDevicesState copyWith({
    bool? isLoading,
    List<SiteAlarmSummary>? summaries,
    String? errorMessage,
    int? totalActiveAlarms,
    int? totalActiveSitesCount,
  }) {
    return AlarmDevicesState(
      isLoading: isLoading ?? this.isLoading,
      summaries: summaries ?? this.summaries,
      errorMessage: errorMessage,
      totalActiveAlarms: totalActiveAlarms ?? this.totalActiveAlarms,
      totalActiveSitesCount:
          totalActiveSitesCount ?? this.totalActiveSitesCount,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    summaries,
    errorMessage,
    totalActiveAlarms,
    totalActiveSitesCount,
  ];
}
