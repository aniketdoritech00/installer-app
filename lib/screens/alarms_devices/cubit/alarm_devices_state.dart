import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/screens/alarms/models/site_alarm_summary.dart';
import 'package:equatable/equatable.dart';

class AlarmDevicesState extends Equatable {
  final bool isLoading;
  final List<SiteAlarmSummary> summaries;
  final List<DigitalAlertModel> siteAlerts;
  final String? errorMessage;
  final int totalActiveAlarms;
  final int totalActiveSitesCount;

  const AlarmDevicesState({
    this.isLoading = false,
    this.summaries = const [],
    this.siteAlerts = const [],
    this.errorMessage,
    this.totalActiveAlarms = 0,
    this.totalActiveSitesCount = 0,
  });

  int get activeAlertsCount =>
      siteAlerts.where((a) => a.isAcknowledged != 0).length;

  AlarmDevicesState copyWith({
    bool? isLoading,
    List<SiteAlarmSummary>? summaries,
    List<DigitalAlertModel>? siteAlerts,
    String? errorMessage,
    int? totalActiveAlarms,
    int? totalActiveSitesCount,
  }) {
    return AlarmDevicesState(
      isLoading: isLoading ?? this.isLoading,
      summaries: summaries ?? this.summaries,
      siteAlerts: siteAlerts ?? this.siteAlerts,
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
        siteAlerts,
        errorMessage,
        totalActiveAlarms,
        totalActiveSitesCount,
      ];
}
