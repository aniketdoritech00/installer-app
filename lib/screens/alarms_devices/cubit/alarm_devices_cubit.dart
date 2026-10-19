import 'package:di_cqur/core/services/alarm_handle.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/alarms/models/site_alarm_summary.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_state.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';

class AlarmDevicesCubit extends Cubit<AlarmDevicesState> {
  final SiteRepository _siteRepository;
  StreamSubscription? _alarmEventSub;
  String? _currentSimNumber;

  AlarmDevicesCubit({SiteRepository? siteRepository})
    : _siteRepository = siteRepository ?? SiteRepository(),
      super(const AlarmDevicesState()) {
    _alarmEventSub = AlarmEventNotifier.onAlarmEvent.listen((_) {
      debugPrint(
        "🔄 [AlarmDevicesCubit] Real-time alarm event received! Reloading summaries & site alerts...",
      );
      loadSiteSummaries();
      if (_currentSimNumber != null) {
        loadAlertsForSite(_currentSimNumber);
      }
    });
  }

  @override
  Future<void> close() {
    _alarmEventSub?.cancel();
    return super.close();
  }

  Future<void> loadSiteSummaries({bool forceLoading = false}) async {
    if (forceLoading || state.summaries.isEmpty) {
      emit(state.copyWith(isLoading: true, errorMessage: null));
    }

    try {
      final sites = await _siteRepository.getAll();
      final alerts = await AlarmRepository.getAlertsByPhone();

      final List<SiteAlarmSummary> summaries = [];

      int totalActiveAlarms = 0;
      int activeSitesCount = 0;

      for (final site in sites) {
        final siteSimClean = AppUtils.cleanPhoneNumber(site.simNumber);

        final siteAlerts = alerts.where((alert) {
          final alertPhoneClean = AppUtils.cleanPhoneNumber(alert.phoneNumber);
          return alertPhoneClean == siteSimClean ||
              (siteSimClean.length >= 8 &&
                  alertPhoneClean.endsWith(siteSimClean)) ||
              (alertPhoneClean.length >= 8 &&
                  siteSimClean.endsWith(alertPhoneClean));
        }).toList();

        siteAlerts.sort((a, b) => b.dateTime.compareTo(a.dateTime));

        final activeAlerts = siteAlerts
            .where((a) => a.isAcknowledged != 0)
            .toList();
        final activeCount = activeAlerts.length;
        final hasActive = activeCount > 0;

        if (hasActive) {
          activeSitesCount++;
          totalActiveAlarms += activeCount;
        }

        summaries.add(
          SiteAlarmSummary(
            site: site,
            alerts: siteAlerts,
            activeAlertsCount: activeCount,
            totalAlertsCount: siteAlerts.length,
            hasActiveAlarm: hasActive,
            latestAlert: siteAlerts.isNotEmpty ? siteAlerts.first : null,
          ),
        );
      }

      summaries.sort((a, b) {
        if (a.hasActiveAlarm != b.hasActiveAlarm) {
          return a.hasActiveAlarm ? -1 : 1;
        }
        return b.activeAlertsCount.compareTo(a.activeAlertsCount);
      });

      emit(
        state.copyWith(
          isLoading: false,
          summaries: summaries,
          totalActiveAlarms: totalActiveAlarms,
          totalActiveSitesCount: activeSitesCount,
        ),
      );
    } catch (e, st) {
      debugPrint("Error loading site alarm summaries: $e\n$st");
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Unable to load alarms: $e',
        ),
      );
    }
  }

  Future<void> loadAlertsForSite(String? simNumber) async {
    _currentSimNumber = simNumber;
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final alerts = await AlarmRepository.getAlertsByPhone();
      final siteAlerts = alerts.where((alert) {
        if (simNumber == null || simNumber.isEmpty) return true;
        final alertClean = AppUtils.cleanPhoneNumber(alert.phoneNumber);
        final siteClean = AppUtils.cleanPhoneNumber(simNumber);
        return alertClean == siteClean ||
            alertClean.contains(siteClean) ||
            siteClean.contains(alertClean);
      }).toList();

      siteAlerts.sort((a, b) {
        final aActive = a.isAcknowledged != 0;
        final bActive = b.isAcknowledged != 0;
        if (aActive != bActive) {
          return aActive ? -1 : 1;
        }
        return b.dateTime.compareTo(a.dateTime);
      });

      emit(state.copyWith(isLoading: false, siteAlerts: siteAlerts));
    } catch (e, st) {
      debugPrint("Error loading alerts for site: $e\n$st");
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to load site alerts: $e',
        ),
      );
    }
  }

  Future<void> handleAlertTap({
    required DigitalAlertModel alert,
    required AlarmCubit alarmCubit,
    required String? simNumber,
  }) async {
    try {
      await NativeAlarmService.stopActiveAlarm();
      if (alert.isAcknowledged != 0) {
        await sl<PanelCommandService>().reset(alert.phoneNumber);
      }
      if (alert.id != null && alert.isAcknowledged != 0) {
        await alarmCubit.isCommandSend(alert.id!, alert.dateTime);
      }
      await loadAlertsForSite(simNumber);
      await loadSiteSummaries();
    } catch (e) {
      debugPrint("Error handling alert tap: $e");
    }
  }
}
