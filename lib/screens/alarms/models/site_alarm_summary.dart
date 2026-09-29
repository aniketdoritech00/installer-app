import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/data/models/create_site_model.dart';

class SiteAlarmSummary {
  final SiteMasterModel site;
  final List<DigitalAlertModel> alerts;
  final int activeAlertsCount;
  final int totalAlertsCount;
  final bool hasActiveAlarm;
  final DigitalAlertModel? latestAlert;

  SiteAlarmSummary({
    required this.site,
    required this.alerts,
    required this.activeAlertsCount,
    required this.totalAlertsCount,
    required this.hasActiveAlarm,
    this.latestAlert,
  });
}
