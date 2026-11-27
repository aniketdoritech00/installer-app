import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/devices/devices_presentation.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/panel_users/penal_user/cubits/panel_user_setting_cubit.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';

class ForegroundSyncObserver with WidgetsBindingObserver {
  static final ForegroundSyncObserver instance = ForegroundSyncObserver._();

  ForegroundSyncObserver._();

  void init() {
    WidgetsBinding.instance.addObserver(this);
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint(
        "🚀 [ForegroundSyncObserver] App Resumed - Triggering Global Data Refresh",
      );
      refreshAllData();
    }
  }

  Future<void> refreshAllData() async {
    try {
      // 0. Reload preferences from disk to capture background isolate changes
      await AppPreferences.reload();

      // 1. Refresh Device Cards / Dashboard
      await sl<DeviceStatusCubit>().loadAll(silent: true);

      // 2. Refresh Alarm History (pulls killed-state persisted alerts)
      await sl<AlarmCubit>().loadAlerts();

      // 3. Refresh Site List
      await sl<DevicesDashboardCubit>().loadSites();

      // 4. Refresh Active Control Screen if phone is set
      final controlCubit = sl<ControlCubit>();
      final String? currentPhone =
          controlCubit.state.lastUpdatedPhone ?? controlCubit.phoneNumber;
      if (currentPhone != null && currentPhone.isNotEmpty) {
        await controlCubit.loadStatus(phoneNo: currentPhone);
      }

      // 5. Refresh Active Zones
      final zoneCubit = sl<ZoneCubit>();
      if (zoneCubit.state is ZoneLoaded) {
        final siteId = (zoneCubit.state as ZoneLoaded).siteId;
        if (siteId != null) {
          await zoneCubit.loadZones(siteId, silent: true);
        }
      }

      // 6. Refresh Panel Users
      final panelUserCubit = sl<PanelUserCubit>();
      final panelPhone = panelUserCubit.state.lastUpdatedPhone;
      if (panelPhone != null && panelPhone.isNotEmpty) {
        await panelUserCubit.loadUsers(panelPhone);
      }

      // 7. Refresh Sync Statuses
      if (currentPhone != null && currentPhone.isNotEmpty) {
        final syncCubit = sl<SyncTimeCubit>();
        for (final type in ConfigType.values) {
          await syncCubit.checkStatus(currentPhone, type);
        }
      }

      debugPrint("✅ [ForegroundSyncObserver] Global Refresh Completed");
    } catch (e) {
      debugPrint("❌ [ForegroundSyncObserver] Global Refresh Failed: $e");
    }
  }
}
