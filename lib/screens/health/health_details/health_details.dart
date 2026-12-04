import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/data/models/settings_model/external_zone_model.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/health/health_details/cubits/health_details_cubit.dart';
import 'package:di_cqur/screens/health/health_details/widgets/health_action_card.dart';
import 'package:di_cqur/screens/health/health_details/widgets/health_section_header.dart';
import 'package:di_cqur/screens/health/health_details/widgets/health_zone_list.dart';
import 'package:di_cqur/screens/health/health_details/widgets/external_zone_items.dart';
import 'package:di_cqur/screens/health/widgets/health_overview_widget.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';

class HealthDetails extends StatelessWidget {
  final DeviceStatus device;
  final String noOfZones;
  final String siteName;
  final String phoneNo;
  final int userId;
  final String? panelType;

  const HealthDetails({
    super.key,
    required this.noOfZones,
    required this.siteName,
    required this.device,
    required this.phoneNo,
    this.userId = 0,
    this.panelType,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HealthDetailsCubit>(
      create: (_) => sl<HealthDetailsCubit>()
        ..initialize(
          phoneNo: phoneNo,
          initialDevice: device,
          userId: userId,
          panelType: panelType,
        ),
      child: _HealthDetailsView(
        device: device,
        noOfZones: noOfZones,
        siteName: siteName,
        phoneNo: phoneNo,
        userId: userId,
        panelType: panelType,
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
  final String? panelType;

  const _HealthDetailsView({
    required this.device,
    required this.noOfZones,
    required this.siteName,
    required this.phoneNo,
    required this.userId,
    this.panelType,
  });

  @override
  State<_HealthDetailsView> createState() => _HealthDetailsViewState();
}

class _HealthDetailsViewState extends State<_HealthDetailsView>
    with WidgetsBindingObserver {
  List<ZoneMasterModel>? _lastKnownZones;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<HealthDetailsCubit>().onAppResumed();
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
          BlocListener<DeviceStatusCubit, DeviceStatusState>(
            listener: (context, state) {
              if (state is DeviceStatusLoaded) {
                context.read<HealthDetailsCubit>().handleDeviceStatusLoaded(
                  state.list,
                );
              }
            },
          ),
          BlocListener<ZoneCubit, ZoneState>(
            listener: (context, state) {
              if (state is ZoneLoaded) {
                _lastKnownZones = state.zones;
                context.read<HealthDetailsCubit>().handleZoneLoaded(state);
              }
            },
          ),
          BlocListener<HealthDetailsCubit, HealthDetailsState>(
            listenWhen: (prev, curr) =>
                prev.actionSuccess != curr.actionSuccess ||
                prev.actionError != curr.actionError,
            listener: (context, state) {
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
            final bool isFireGuard =
                state.isFireGuard ??
                (widget.panelType != null &&
                        widget.panelType!.trim().isNotEmpty
                    ? AppUtils.isFireGuard(widget.panelType)
                    : AppSingleton.isFireGuard);

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                HealthActionCard(
                  scheme: scheme,
                  onRefresh: () => context
                      .read<HealthDetailsCubit>()
                      .confirmAndRefreshHealth(context),
                  isLoading: state.isHealthLoading,
                ),
                20.verticalSpace,
                HealthSectionHeader(
                  scheme: scheme,
                  title: 'Health Overview',
                  subtitle: 'Current status of your panel',
                ),
                12.verticalSpace,
                HealthOverviewWidget(
                  scheme: scheme,
                  device: currentDevice,
                  isFireGuard: isFireGuard,
                ),
                26.verticalSpace,
                BlocBuilder<ZoneCubit, ZoneState>(
                  builder: (context, zoneState) {
                    if (zoneState is ZoneLoaded) {
                      _lastKnownZones = zoneState.zones;
                    }
                    final actualCount = (zoneState is ZoneLoaded)
                        ? zoneState.zones.length
                        : (_lastKnownZones?.length ?? 0);
                    final configuredCount = int.tryParse(widget.noOfZones);
                    return HealthSectionHeader(
                      scheme: scheme,
                      title: 'Zones $actualCount',
                      subtitle: configuredCount == null
                          ? 'Monitor your panel zones'
                          : 'Showing $actualCount of $configuredCount configured panel zones',
                      subTrailing: CommandGlassButton(
                        onPressed: () => context
                            .read<HealthDetailsCubit>()
                            .confirmAndSyncZones(context),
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
                  isFireGuard: isFireGuard,
                ),
                BlocBuilder<ZoneCubit, ZoneState>(
                  builder: (context, zoneState) {
                    if (zoneState is! ZoneLoaded ||
                        zoneState.externalZones.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    return Padding(
                      padding: const EdgeInsets.only(top: 26),
                      child: _ExternalZoneSection(
                        scheme: scheme,
                        zones: zoneState.externalZones,
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ExternalZoneSection extends StatelessWidget {
  final ColorScheme scheme;
  final List<ExternalZoneModel> zones;

  const _ExternalZoneSection({required this.scheme, required this.zones});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HealthSectionHeader(
          scheme: scheme,
          title: 'External Zones ${zones.length}',
          subtitle: 'External panel zone alarms',
        ),
        12.verticalSpace,
        CommonContainer(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(alpha: 0.025),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: List.generate(zones.length, (index) {
              final zone = zones[index];
              return ExternalZoneItems(
                key: ValueKey(
                  'external_zone_${zone.externalZoneIndex}_${zone.zoneIndex}',
                ),
                scheme: scheme,
                externalZoneNumber: zone.externalZoneIndex,
                zoneNumber: zone.zoneIndex,
                zoneLabel: zone.zoneLabel,
                message: zone.zoneMessage,
                isLast: index == zones.length - 1,
              );
            }),
          ),
        ),
      ],
    );
  }
}
