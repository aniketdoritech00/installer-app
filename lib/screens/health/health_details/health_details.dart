import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/health/health_details/cubits/health_details_cubit.dart';
import 'package:di_cqur/screens/health/health_details/widgets/health_action_card.dart';
import 'package:di_cqur/screens/health/health_details/widgets/health_section_header.dart';
import 'package:di_cqur/screens/health/health_details/widgets/health_zone_list.dart';
import 'package:di_cqur/screens/health/widgets/health_overview_widget.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';

class HealthDetails extends StatelessWidget {
  final DeviceStatus device;
  final String noOfZones;
  final String siteName;
  final String phoneNo;
  final int userId;

  const HealthDetails({
    super.key,
    required this.noOfZones,
    required this.siteName,
    required this.device,
    required this.phoneNo,
    this.userId = 0,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HealthDetailsCubit>(
      create: (_) => sl<HealthDetailsCubit>()
        ..initialize(phoneNo: phoneNo, initialDevice: device, userId: userId),
      child: _HealthDetailsView(
        device: device,
        noOfZones: noOfZones,
        siteName: siteName,
        phoneNo: phoneNo,
        userId: userId,
      ),
    );
  }
}

class _HealthDetailsView extends StatefulWidget {
  final DeviceStatus device;
  final String noOfZones;
  final String siteName;
  final String phoneNo;
  final int userId;

  const _HealthDetailsView({
    required this.device,
    required this.noOfZones,
    required this.siteName,
    required this.phoneNo,
    required this.userId,
  });

  @override
  State<_HealthDetailsView> createState() => _HealthDetailsViewState();
}

class _HealthDetailsViewState extends State<_HealthDetailsView>
    with WidgetsBindingObserver {
  List<ZoneMasterModel>? _lastKnownZones;
  StreamSubscription? _alarmSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _alarmSub = AlarmEventNotifier.onAlarmEvent.listen((_) async {
      if (!mounted) return;
      debugPrint(
        "[HealthDetails] Live Alarm/Reset event received, updating Health UI...",
      );
      await context.read<HealthDetailsCubit>().refreshDeviceStatus();
      if (!mounted) return;
      final siteId = context.read<HealthDetailsCubit>().state.siteId;
      if (siteId != null) {
        context.read<ZoneCubit>().loadZones(siteId, silent: true);
      }
    });
  }

  @override
  void dispose() {
    _alarmSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<HealthDetailsCubit>().onAppResumed();
      context.read<DeviceStatusCubit>().loadAll(silent: true);

      final siteId = context.read<HealthDetailsCubit>().state.siteId;
      if (siteId != null) {
        context.read<ZoneCubit>().loadZones(siteId, silent: true);
      }
    }
  }

  Future<void> _onRefreshHealth(BuildContext context) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Get Health Status',
      message:
          'Are you sure you want to request the latest health status from the panel? This will send an SMS and wait for ${AppConstants.getTotalTimeoutSeconds()} seconds.',
      okText: 'Get Health',
      icon: Icons.sync_rounded,
    );

    if (confirmed == true && context.mounted) {
      context.read<HealthDetailsCubit>().requestHealthStatus();
    }
  }

  Future<void> _onSyncZones(BuildContext context) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Fetch Zones',
      message:
          'Are you sure you want to request the latest Zones status from the panel? This will send an SMS and wait for ${AppConstants.getTotalTimeoutSeconds()} seconds.',
      okText: 'Get Zones',
      icon: Icons.grid_view_rounded,
    );

    if (confirmed == true && context.mounted) {
      context.read<HealthDetailsCubit>().requestZoneSync();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return CustomScaffold(
      title: 'Health Details',
      subtitle: widget.siteName,
      body: MultiBlocListener(
        listeners: [
          // Listen to global DeviceStatus updates from incoming SMS / DB
          BlocListener<DeviceStatusCubit, DeviceStatusState>(
            listener: (context, state) {
              if (state is DeviceStatusLoaded) {
                final cleanedTarget = AppPreferences.normalizePhone(
                  widget.phoneNo,
                );
                final matches = state.list
                    .where(
                      (s) =>
                          AppPreferences.normalizePhone(s.phoneNo) ==
                          cleanedTarget,
                    )
                    .toList();
                if (matches.isNotEmpty) {
                  matches.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
                  context.read<HealthDetailsCubit>().handleIncomingDeviceStatus(
                    matches.first,
                  );
                }
              }
            },
          ),
          BlocListener<ZoneCubit, ZoneState>(
            listener: (context, state) {
              if (state is ZoneLoaded) {
                _lastKnownZones = state.zones;
                if (state.siteId != null) {
                  context.read<HealthDetailsCubit>().handleIncomingZoneSync(
                    siteId: state.siteId!,
                    isFromSms: state.isFromSms,
                  );
                }
              }
            },
          ),
          BlocListener<HealthDetailsCubit, HealthDetailsState>(
            listenWhen: (prev, curr) =>
                prev.siteId != curr.siteId ||
                prev.actionSuccess != curr.actionSuccess ||
                prev.actionError != curr.actionError,
            listener: (context, state) {
              if (state.siteId != null) {
                context.read<ZoneCubit>().loadZones(
                  state.siteId!,
                  silent: true,
                );
              }

              if (state.actionSuccess != null) {
                context.showSuccess(state.actionSuccess!);
                context.read<HealthDetailsCubit>().clearNotification();
              } else if (state.actionError != null) {
                context.showError(state.actionError!);
                context.read<HealthDetailsCubit>().clearNotification();
              }
            },
          ),
        ],
        child: BlocBuilder<HealthDetailsCubit, HealthDetailsState>(
          builder: (context, state) {
            final currentDevice = state.device ?? widget.device;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                HealthActionCard(
                  scheme: scheme,
                  onRefresh: () => _onRefreshHealth(context),
                  isLoading: state.isHealthLoading,
                ),
                20.verticalSpace,
                HealthSectionHeader(
                  scheme: scheme,
                  title: 'Health Overview',
                  subtitle: 'Current status of your panel',
                ),
                12.verticalSpace,
                HealthOverviewWidget(scheme: scheme, device: currentDevice),
                26.verticalSpace,
                BlocBuilder<ZoneCubit, ZoneState>(
                  builder: (context, zoneState) {
                    if (zoneState is ZoneLoaded) {
                      _lastKnownZones = zoneState.zones;
                    }
                    final actualCount = (zoneState is ZoneLoaded)
                        ? zoneState.zones.length
                        : (_lastKnownZones?.length ?? 0);

                    return HealthSectionHeader(
                      scheme: scheme,
                      title: 'Zones $actualCount',
                      subtitle: 'Monitor your panel zones',
                      subTrailing: CommandGlassButton(
                        onPressed: () => _onSyncZones(context),
                        label: 'Sync All',
                        icon: Icons.sync_rounded,
                        loading: state.isZoneLoading,
                        size: GlassButtonSize.small,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                    );
                  },
                ),
                12.verticalSpace,
                HealthZoneList(
                  scheme: scheme,
                  device: currentDevice,
                  initialZones: _lastKnownZones,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
