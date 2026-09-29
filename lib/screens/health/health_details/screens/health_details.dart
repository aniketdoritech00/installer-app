import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/health/widgets/build_empty_card.dart';
import 'package:di_cqur/screens/health/widgets/health_overview_widget.dart';
import 'package:di_cqur/screens/health/widgets/zone_items.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';

class HealthDetails extends StatefulWidget {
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
  State<HealthDetails> createState() => _HealthDetailsState();
}

class _HealthDetailsState extends State<HealthDetails>
    with WidgetsBindingObserver {
  bool _receiving = false;
  bool _fetchingZones = false;
  Timer? _healthTimer;
  Timer? _zoneTimer;
  int? _siteId;
  DateTime? _healthRequestTime;
  DateTime? _zoneRequestTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initSiteData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _healthTimer?.cancel();
    _zoneTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<DeviceStatusCubit>().loadAll();
    }
  }

  Future<void> _initSiteData() async {
    final site = await SiteRepository().getByPhone(widget.phoneNo);
    if (site != null && site.id != null) {
      if (mounted) {
        setState(() {
          _siteId = site.id;
        });
        await context.read<ZoneCubit>().loadZones(site.id!);
      }
    }
  }

  Future<void> _fetchZoneDetails() async {
    if (_fetchingZones) return;

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Fetch Zones',
      message:
          'Are you sure you want to request the latest Zones status from the panel? This will send an SMS and wait for 90 seconds.',
      okText: 'Get Zones',
      icon: Icons.sync_rounded,
    );

    if (confirmed != true) return;

    setState(() {
      _fetchingZones = true;
      _zoneRequestTime = DateTime.now();
    });

    _zoneTimer?.cancel();
    _zoneTimer = Timer(const Duration(seconds: 90), () {
      if (mounted && _fetchingZones) {
        setState(() {
          _fetchingZones = false;
        });
        context.showError(
          'Sync Failed: No response from panel within 90 seconds.',
        );
      }
    });

    try {
      sl<PanelCommandService>().fetchZonesAll(widget.phoneNo, 'Test Label');
    } catch (error) {
      debugPrint('[HealthDetails] Zone fetch error: $error');
      _zoneTimer?.cancel();
      if (!mounted) return;
      setState(() {
        _fetchingZones = false;
      });
      context.showError('Unable to request zone status.');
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
              if (state is DeviceStatusLoaded && _receiving) {
                bool isUpdated = false;
                if (state.lastUpdatedPhone != null) {
                  final cleanedIncoming = AppPreferences.normalizePhone(
                    state.lastUpdatedPhone ?? '',
                  );
                  final cleanedCurrent = AppPreferences.normalizePhone(
                    widget.phoneNo,
                  );
                  if (cleanedIncoming == cleanedCurrent) {
                    isUpdated = true;
                  }
                }
                if (!isUpdated && _healthRequestTime != null) {
                  final device = _resolveDevice(state);
                  final receivedAt = DateTime.tryParse(device.receivedAt);
                  if (receivedAt != null &&
                      receivedAt.isAfter(_healthRequestTime!)) {
                    isUpdated = true;
                  }
                }
                if (isUpdated) {
                  _healthTimer?.cancel();
                  setState(() => _receiving = false);
                  context.showSuccess('Health status updated successfully.');
                }
              }
            },
          ),
          BlocListener<ZoneCubit, ZoneState>(
            listener: (context, state) async {
              if (state is ZoneLoaded && _fetchingZones) {
                if (state.siteId == _siteId) {
                  bool isUpdated = state.isFromSms;
                  if (!isUpdated &&
                      _zoneRequestTime != null &&
                      _siteId != null) {
                    final lastSyncStr = await AppPreferences.get(
                      "lastZoneSyncTime_$_siteId",
                      "",
                    );
                    final lastSyncTime = DateTime.tryParse(
                      lastSyncStr.toString(),
                    );
                    if (lastSyncTime != null &&
                        lastSyncTime.isAfter(_zoneRequestTime!)) {
                      isUpdated = true;
                    }
                  }

                  if (isUpdated) {
                    _zoneTimer?.cancel();
                    setState(() => _fetchingZones = false);
                    context.showSuccess('Zones synchronized successfully.');
                  }
                }
              }
            },
          ),
        ],
        child: BlocBuilder<DeviceStatusCubit, DeviceStatusState>(
          builder: (context, state) {
            final device = _resolveDevice(state);
            return Stack(
              children: [
                ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    _buildHealthAction(scheme),
                    20.verticalSpace,
                    _buildSectionHeader(
                      scheme,
                      title: 'Health Overview',
                      subtitle: 'Current status of your panel',
                    ),
                    12.verticalSpace,
                    HealthOverviewWidget(scheme: scheme, device: device),
                    26.verticalSpace,
                    BlocBuilder<ZoneCubit, ZoneState>(
                      builder: (context, state) {
                        int actualCount = 0;
                        if (state is ZoneLoaded) {
                          actualCount = state.zones.length;
                        }
                        return _buildSectionHeader(
                          scheme,
                          title: 'Zones $actualCount',
                          subtitle: 'Monitor your panel zones',
                          subTrailing: _fetchButton(
                            onPressed: _fetchZoneDetails,
                            label: 'Sync All',
                            icon: Icons.sync_rounded,
                            isLoading: _fetchingZones,
                          ),
                        );
                      },
                    ),
                    12.verticalSpace,
                    _buildZoneList(scheme, device),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  DeviceStatus _resolveDevice(DeviceStatusState state) {
    if (state is! DeviceStatusLoaded) {
      return widget.device;
    }

    final cleanedPhone = AppUtils.cleanPhoneNumber(widget.phoneNo);

    final matches = state.list
        .where(
          (status) => AppUtils.cleanPhoneNumber(status.phoneNo) == cleanedPhone,
        )
        .toList();

    if (matches.isEmpty) {
      return widget.device;
    }

    matches.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));

    return matches.first;
  }

  Future<void> _refreshHealth() async {
    if (_receiving) return;

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Get Health Status',
      message:
          'Are you sure you want to request the latest health status from the panel? This will send an SMS and wait for 90 seconds.',
      okText: 'Get Health',
      icon: Icons.sync_rounded,
    );

    if (confirmed != true) return;

    setState(() {
      _receiving = true;
      _healthRequestTime = DateTime.now();
    });

    _healthTimer?.cancel();
    _healthTimer = Timer(const Duration(seconds: 90), () {
      if (mounted && _receiving) {
        setState(() {
          _receiving = false;
        });
        context.showError(
          'Health Update Failed: No response within 90 seconds.',
        );
      }
    });

    try {
      sl<PanelCommandService>().healthCheck(widget.phoneNo, widget.userId);
    } catch (error) {
      debugPrint('[HealthDetails] Health check error: $error');
      _healthTimer?.cancel();
      if (!mounted) return;
      setState(() {
        _receiving = false;
      });
      context.showError('Unable to request health status.');
    }
  }

  Widget _buildHealthAction(ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(Icons.sync_rounded, color: scheme.primary, size: 21),
          ),
          11.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Health Status',
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                2.verticalSpace,
                Text(
                  'Get the latest panel status',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.60),
                  ),
                ),
              ],
            ),
          ),
          8.horizontalSpace,
          _receiving
              ? SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                )
              : AppButton(
                  text: 'Get Health',
                  icon: Icons.refresh_rounded,
                  onPressed: _refreshHealth,
                  isLoading: false,
                  width: 130,
                  height: 40,
                  borderRadius: 12,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    ColorScheme scheme, {
    required String title,
    required String subtitle,
    Widget? trailing,
    Widget? subTrailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              3.verticalSpace,
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.60),
                ),
              ),
            ],
          ),
        ),
        ?trailing,
        if (subTrailing != null) ...[10.horizontalSpace, subTrailing],
      ],
    );
  }

  Widget _fetchButton({
    required VoidCallback onPressed,
    String label = 'Fetch',
    IconData icon = Icons.refresh_rounded,
    Color? color,
    bool isLoading = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final primary = color ?? scheme.primary;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(12),
          hoverColor: primary.withValues(alpha: 0.05),
          splashColor: primary.withValues(alpha: 0.1),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: primary.withValues(alpha: 0.22),
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLoading)
                  SizedBox(
                    height: 14,
                    width: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: primary,
                    ),
                  )
                else
                  Icon(icon, size: 15, color: primary),
                8.horizontalSpace,
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _resolveZoneCharStatus(String codeString, int index) {
    final clean = codeString.trim().replaceAll(' ', '').toUpperCase();
    if (index >= 0 && index < clean.length) {
      final char = clean[index];
      if (char == 'F') return 'Fire';
      if (char == 'S') return 'Short';
      if (char == 'I') return 'Isolate';
      if (char == 'N') return 'Normal';
    }
    return '';
  }

  Widget _buildZoneList(ColorScheme scheme, DeviceStatus device) {
    return BlocBuilder<ZoneCubit, ZoneState>(
      builder: (context, state) {
        if (state is ZoneLoading) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (state is ZoneLoaded) {
          final zones = state.zones;

          if (zones.isEmpty) {
            return BuildEmptyCard(
              scheme: scheme,
              icon: Icons.grid_off_rounded,
              title: 'No zones available',
              subtitle:
                  'Click "Sync All Zones" to fetch zone information from the panel.',
            );
          }

          return Container(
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
                final zoneModel = zones[index];
                final zoneNumber = zoneModel.zoneIndex ?? (index + 1);

                String? wiredOverride;
                String? rfOverride;

                if (AppSingleton.isFireGuard) {
                  wiredOverride = _resolveZoneCharStatus(
                    device.wiredZone.isNotEmpty
                        ? device.wiredZone
                        : device.wiredStatus,
                    index,
                  );
                  rfOverride = _resolveZoneCharStatus(
                    device.rfZone.isNotEmpty ? device.rfZone : device.rfStatus,
                    index,
                  );
                }

                return ZoneItems(
                  scheme: scheme,
                  zoneNumber: zoneNumber,
                  isLast: index == zones.length - 1,
                  isActive: zoneModel.isActive ?? true,
                  zoneModel: zoneModel,
                  wiredStatusOverride: wiredOverride,
                  rfStatusOverride: rfOverride,
                );
              }),
            ),
          );
        }

        if (state is ZoneError) {
          return BuildEmptyCard(
            scheme: scheme,
            icon: Icons.error_outline_rounded,
            title: 'Error loading zones',
            subtitle: state.message,
          );
        }

        return BuildEmptyCard(
          scheme: scheme,
          icon: Icons.sync_rounded,
          title: 'Sync Required',
          subtitle: 'Please sync to see zone details.',
        );
      },
    );
  }
}
