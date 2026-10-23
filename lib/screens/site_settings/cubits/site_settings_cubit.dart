import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/short_popup.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/site_settings/cubits/site_settings_state.dart';

class SiteSettingsCubit extends Cubit<SiteSettingsState> {
  final SiteRepository _repository;

  SiteSettingsCubit({SiteRepository? repository})
      : _repository = repository ?? SiteRepository(),
        super(const SiteSettingsState());

  Future<void> loadSite(SiteMasterModel initialSite) async {
    emit(state.copyWith(site: initialSite, isLoading: true));

    try {
      if (initialSite.id != null) {
        final latestSite = await _repository.getById(initialSite.id!);
        if (latestSite != null && !isClosed) {
          emit(state.copyWith(site: latestSite, isLoading: false));
          return;
        }
      }
      emit(state.copyWith(isLoading: false));
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      }
    }
  }

  void openZoneSettings(BuildContext context) {
    final site = state.site;
    if (site == null) return;

    final zoneNumber = int.tryParse(site.numberOfZone);
    if (zoneNumber == null) {
      context.showWarning('Invalid zone number');
      return;
    }

    context.pushNamed(
      AppRouteNames.zoneSettings,
      extra: ScreenArgs(
        site: site,
        siteName: site.siteName,
        siteId: site.id ?? 0,
        simNumber: site.simNumber,
        zoneNumber: zoneNumber,
      ),
    );
  }

  void openPanelUsers(BuildContext context) {
    final site = state.site;
    if (site == null) return;

    context.pushNamed(
      AppRouteNames.panelUsers,
      extra: ScreenArgs(
        site: site,
        siteName: site.siteName,
        simNumber: site.simNumber,
      ),
    );
  }

  void openDialSettings(BuildContext context) {
    final site = state.site;
    if (site == null) return;

    context.pushNamed(
      AppRouteNames.dialSettings,
      extra: ScreenArgs(
        site: site,
        siteName: site.siteName,
        simNumber: site.simNumber,
      ),
    );
  }

  void openProtectionMode(BuildContext context) {
    final site = state.site;
    if (site == null) return;

    context.pushNamed(
      AppRouteNames.protectionMode,
      extra: ScreenArgs(
        site: site,
        siteName: site.siteName,
        simNumber: site.simNumber,
      ),
    );
  }

  void openChangePasscode(BuildContext context) {
    final site = state.site;
    if (site == null) return;

    if (site.panelPin.isNotEmpty) {
      context.pushNamed(
        AppRouteNames.changePasscode,
        extra: ScreenArgs(
          site: site,
          siteName: site.siteName,
          panelPin: site.panelPin,
          simNumber: site.simNumber,
        ),
      );
    } else {
      showCallerIdMiniPopup(context, 'Caller ID Enabled');
    }
  }

  void openSwitchControl(BuildContext context) {
    final site = state.site;
    if (site == null) return;

    context.pushNamed(
      AppRouteNames.switchControl,
      extra: ScreenArgs(
        site: site,
        siteName: site.siteName,
        simNumber: site.simNumber,
      ),
    );
  }

  void openSyncTime(BuildContext context) {
    final site = state.site;
    if (site == null) return;

    context.pushNamed(
      AppRouteNames.syncTime,
      extra: ScreenArgs(site: site, simNumber: site.simNumber),
    );
  }

  void openAlarmTime(BuildContext context) {
    final site = state.site;
    if (site == null) return;

    context.pushNamed(
      AppRouteNames.alarmTime,
      extra: ScreenArgs(site: site, simNumber: site.simNumber),
    );
  }

  void openDelaySettings(BuildContext context) {
    final site = state.site;
    if (site == null) return;

    context.pushNamed(
      AppRouteNames.delayTime,
      extra: ScreenArgs(site: site, simNumber: site.simNumber),
    );
  }

  void openRPLogs(BuildContext context) {
    final site = state.site;
    if (site == null) return;

    context.pushNamed(
      AppRouteNames.commandLogs,
      extra: ScreenArgs(site: site, simNumber: site.simNumber),
    );
  }
}
