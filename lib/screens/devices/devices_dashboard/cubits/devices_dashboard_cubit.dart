import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/auth/repositories/auth_db_service.dart';
import 'package:di_cqur/screens/auth/screens/auth_gateway.dart';
import 'package:di_cqur/screens/devices/devices_dashboard/widgets/device_type_selection_dialog.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';

part 'devices_dashboard_state.dart';

class DevicesDashboardCubit extends Cubit<DevicesDashboardState> {
  final SiteRepository _repository;
  StreamSubscription? _alarmEventSub;

  DevicesDashboardCubit({SiteRepository? repository})
      : _repository = repository ?? SiteRepository(),
        super(const DevicesDashboardInitial()) {
    _alarmEventSub = AlarmEventNotifier.onAlarmEvent.listen((_) {
      debugPrint("🔄 [DevicesDashboardCubit] Real-time alarm event received! Reloading sites...");
      loadSites(forceLoading: true);
    });
  }

  @override
  Future<void> close() {
    _alarmEventSub?.cancel();
    return super.close();
  }

  Future<void> loadSites({bool forceLoading = false}) async {
    if (forceLoading || state is! DevicesDashboardLoaded) {
      emit(const DevicesDashboardLoading());
    }
    try {
      final sites = await _repository.getAll();
      final alerts = await AlarmRepository.getAlertsByPhone();
      final isBiometricEnabled = await AuthDbService.isBiometricEnabled();

      sites.sort((a, b) {
        final aSimClean = AppUtils.cleanPhoneNumber(a.simNumber);
        final bSimClean = AppUtils.cleanPhoneNumber(b.simNumber);

        final aAlerts = alerts.where((alert) {
          final phoneClean = AppUtils.cleanPhoneNumber(alert.phoneNumber);
          return phoneClean == aSimClean ||
              phoneClean.contains(aSimClean) ||
              aSimClean.contains(phoneClean);
        }).toList();

        final bAlerts = alerts.where((alert) {
          final phoneClean = AppUtils.cleanPhoneNumber(alert.phoneNumber);
          return phoneClean == bSimClean ||
              phoneClean.contains(bSimClean) ||
              bSimClean.contains(phoneClean);
        }).toList();

        final aActive = aAlerts.any((al) => al.isAcknowledged != 0);
        final bActive = bAlerts.any((al) => al.isAcknowledged != 0);

        if (aActive != bActive) {
          return aActive ? -1 : 1;
        }

        final aActiveCount = aAlerts.where((al) => al.isAcknowledged != 0).length;
        final bActiveCount = bAlerts.where((al) => al.isAcknowledged != 0).length;

        if (aActiveCount != bActiveCount) {
          return bActiveCount.compareTo(aActiveCount);
        }

        return 0;
      });

      emit(
        DevicesDashboardLoaded(sites, isBiometricEnabled: isBiometricEnabled),
      );
    } catch (e) {
      if (state is! DevicesDashboardLoaded) {
        emit(DevicesDashboardError('Failed to load devices: $e'));
      }
    }
  }

  Future<void> loadBiometricStatus() async {
    try {
      final isBiometricEnabled = await AuthDbService.isBiometricEnabled();
      if (state is DevicesDashboardLoaded) {
        final current = state as DevicesDashboardLoaded;
        if (current.isBiometricEnabled != isBiometricEnabled) {
          emit(current.copyWith(isBiometricEnabled: isBiometricEnabled));
        }
      }
    } catch (_) {}
  }

  Future<void> updateBiometricStatus(bool enabled) async {
    try {
      await AuthDbService.updateBiometric(enabled);
      if (state is DevicesDashboardLoaded) {
        final current = state as DevicesDashboardLoaded;
        emit(current.copyWith(isBiometricEnabled: enabled));
      }
    } catch (_) {}
  }

  Future<void> updateDeviceStatus(String mobile, int isEnable) async {
    try {
      await _repository.updateDeviceStatus(mobile, isEnable);
      await loadSites();
    } catch (e) {
      emit(DevicesDashboardError('Failed to update device status: $e'));
    }
  }

  Future<void> disableDevice(String mobile) async {
    await updateDeviceStatus(mobile, 0);
  }

  Future<void> enableDevice(String mobile) async {
    await updateDeviceStatus(mobile, 1);
  }

  Future<bool> deleteSite(int id) async {
    try {
      await _repository.delete(id);
      await loadSites();
      return true;
    } catch (e) {
      emit(DevicesDashboardError('Failed to delete device: $e'));
      return false;
    }
  }

  Future<void> openAddDevice(BuildContext context) async {
    HapticFeedback.selectionClick();

    final selectedType = await DeviceTypeSelectionDialog.show(context);

    if (selectedType == null || !context.mounted) return;

    await context.pushNamed(
      AppRouteNames.addDevice,
      extra: ScreenArgs(initialPanelType: selectedType),
    );

    if (context.mounted) {
      await loadSites();
    }
  }

  Future<void> openEditDevice(
    BuildContext context,
    SiteMasterModel site,
  ) async {
    HapticFeedback.selectionClick();

    await context.pushNamed(
      AppRouteNames.addDevice,
      extra: ScreenArgs(
        isEdit: true,
        site: site,
        simNumber: site.simNumber,
        initialPanelType: site.panelType,
      ),
    );

    if (context.mounted) {
      await loadSites();
    }
  }

  Future<void> handleDeleteDevice(
    BuildContext context,
    SiteMasterModel site,
  ) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Delete Device',
      message:
          'Are you sure you want to delete "${site.siteName}"?\n\nThis action cannot be undone.',
      cancelText: 'Cancel',
      okText: 'Delete',
      icon: Icons.delete_forever_rounded,
      primaryColor: Theme.of(context).colorScheme.error,
    );

    if (confirmed != true || !context.mounted) return;

    await _openDeleteVerification(context, site);
  }

  Future<void> _openDeleteVerification(
    BuildContext context,
    SiteMasterModel site,
  ) async {
    await Navigator.of(context, rootNavigator: true).push(
      PageTransition(
        type: PageTransitionType.rightToLeft,
        child: AuthGatewayScreen(
          key: const ValueKey('delete_verification'),
          onAuthSuccess: () async {
            if (!context.mounted) return;
            if (Navigator.of(context, rootNavigator: true).canPop()) {
              Navigator.of(context, rootNavigator: true).pop();
            }
            final success = await deleteSite(site.id!);
            if (!context.mounted) return;
            if (success) {
              context.showSuccess('${site.siteName} deleted successfully');
            } else {
              context.showWarning('Unable to delete device');
            }
          },
        ),
      ),
    );
  }
}
