import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/repository/site_repo.dart';
import 'package:di_cqur/ui/screens/health_details/widgets/zone_items.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/country_code_cleaner.dart';
import 'package:di_cqur/widget/health_status/matric_ui.dart';
import 'package:di_cqur/widget/overlay_transparent.dart';

import '../../../../cubits/controls/controls_cubit.dart';
import '../../../../cubits/device_status/device_status_cubit.dart';
import '../../../../db/db_model/device_status_model.dart';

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

class _HealthDetailsState extends State<HealthDetails> {
  bool _receiving = false;
  bool _fetchingZones = false;
  Timer? _healthTimer;
  Timer? _zoneTimer;
  int? _siteId;

  @override
  void initState() {
    super.initState();
    _initSiteData();
  }

  @override
  void dispose() {
    _healthTimer?.cancel();
    _zoneTimer?.cancel();
    super.dispose();
  }

  Future<void> _initSiteData() async {
    final site = await SiteRepository().getByPhone(widget.phoneNo);
    if (site != null && site.id != null) {
      if (mounted) {
        setState(() {
          _siteId = site.id;
        });
        // Load zones from DB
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
    });

    _zoneTimer?.cancel();
    _zoneTimer = Timer(const Duration(seconds: 90), () {
      if (mounted && _fetchingZones) {
        setState(() {
          _fetchingZones = false;
        });
        _showMessage(
          'Sync Failed: No response from panel within 90 seconds.',
          error: true,
        );
      }
    });

    try {
      context.read<ControlCubit>().fetchZonesAll(widget.phoneNo, 'Test Label');
    } catch (error) {
      debugPrint('[HealthDetails] Zone fetch error: $error');
      _zoneTimer?.cancel();
      if (!mounted) return;
      setState(() {
        _fetchingZones = false;
      });
      _showMessage('Unable to request zone status.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return CustomScaffold(
      title: 'Health Details',
      subtitle: widget.siteName,
      centerTitle: false,
      body: MultiBlocListener(
        listeners: [
          BlocListener<DeviceStatusCubit, DeviceStatusState>(
            listener: (context, state) {
              if (state is DeviceStatusLoaded && _receiving) {
                _healthTimer?.cancel();
                setState(() => _receiving = false);
                _showMessage('Health status updated successfully.');
              }
            },
          ),
          BlocListener<ZoneCubit, ZoneState>(
            listener: (context, state) {
              if (state is ZoneLoaded && _fetchingZones) {
                _zoneTimer?.cancel();
                setState(() => _fetchingZones = false);
                _showMessage('Zones synchronized successfully.');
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
                    _buildMetricsGrid(scheme, device),
                    26.verticalSpace,
                    BlocBuilder<ZoneCubit, ZoneState>(
                      builder: (context, state) {
                        int actualCount = 0;
                        if (state is ZoneLoaded) {
                          actualCount = state.zones.length;
                        }
                        return _buildSectionHeader(
                          scheme,
                          title: 'Zones',
                          subtitle: 'Monitor your panel zones',
                          trailing: _buildCountBadge(
                            scheme,
                            '$actualCount',
                            'Zones',
                          ),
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
                if (_receiving)
                  const StatusOverlay(text: 'Refreshing Health...'),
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

    final cleanedPhone = cleanPhoneNumber(widget.phoneNo);

    final matches = state.list
        .where((status) => cleanPhoneNumber(status.phoneNo) == cleanedPhone)
        .toList();

    if (matches.isEmpty) {
      debugPrint('[HealthDetails] No status found for $cleanedPhone');

      return widget.device;
    }

    matches.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));

    final latest = matches.first;

    debugPrint(
      '[HealthDetails] Latest status: '
      '${latest.systemStatus}',
    );

    return latest;
  }

  Future<void> _refreshHealth() async {
    if (_receiving) return;

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Refresh Health',
      message:
          'Are you sure you want to request the latest health status from the panel? This will send an SMS and wait for 90 seconds.',
      okText: 'Get Status',
      icon: Icons.sync_rounded,
    );

    if (confirmed != true) return;

    setState(() {
      _receiving = true;
    });

    _healthTimer?.cancel();
    _healthTimer = Timer(const Duration(seconds: 90), () {
      if (mounted && _receiving) {
        setState(() {
          _receiving = false;
        });
        _showMessage(
          'Health Update Failed: No response within 90 seconds.',
          error: true,
        );
      }
    });

    try {
      context.read<ControlCubit>().healthCheck(widget.phoneNo, widget.userId);
    } catch (error) {
      debugPrint('[HealthDetails] Health check error: $error');
      _healthTimer?.cancel();
      if (!mounted) return;
      setState(() {
        _receiving = false;
      });
      _showMessage('Unable to request health status.', error: true);
    }
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          elevation: 4,
          backgroundColor: error ? scheme.error : scheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          content: Row(
            children: [
              Icon(
                error
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              10.horizontalSpace,
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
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
          SizedBox(
            height: 40,
            child: FilledButton(
              onPressed: _receiving ? null : _refreshHealth,
              style: FilledButton.styleFrom(
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: _receiving
                    ? const SizedBox(
                        key: ValueKey('loading'),
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Row(
                        key: ValueKey('getHealth'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh_rounded, size: 17),
                          5.horizontalSpace,
                          Text(
                            'Get Health',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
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
        if (trailing != null) trailing,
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

  Widget _buildCountBadge(ColorScheme scheme, String count, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.grid_view_rounded, size: 14, color: scheme.primary),
          5.horizontalSpace,
          Text(
            '$count $label',
            style: TextStyle(
              color: scheme.primary,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(ColorScheme scheme, DeviceStatus device) {
    final signal = getSignalUI(device.signal);

    final battery = getBatteryUI(device.battery);

    // Final statuses for Wired/RF
    final wiredSys = device.wiredStatus.isNotEmpty
        ? device.wiredStatus
        : device.systemStatus;
    final rfSys = device.rfStatus.isNotEmpty
        ? device.rfStatus
        : device.systemStatus;

    final metrics = <Widget>[
      _buildMetricCard(
        scheme: scheme,
        icon: Icons.power_rounded,
        title: 'Main Power',
        value: powerStatus(device.mainsPower),
        accent: Colors.orange,
      ),
      _buildMetricCard(
        scheme: scheme,
        icon: Icons.solar_power_rounded,
        title: 'Solar Power',
        value: powerStatus(device.solarPower),
        accent: Colors.amber,
      ),
      _buildMetricCard(
        scheme: scheme,
        icon: Icons.security,
        title: 'Wired System',
        value: wiredSys.isEmpty ? "-" : wiredSys,
        accent: wiredSys.toUpperCase().contains("ARMED")
            ? Colors.red
            : Colors.green,
      ),
      _buildMetricCard(
        scheme: scheme,
        icon: Icons.wifi_protected_setup_rounded,
        title: 'RF System',
        value: rfSys.isEmpty ? "-" : rfSys,
        accent: rfSys.toUpperCase().contains("ARMED")
            ? Colors.red
            : Colors.green,
      ),
      _buildMetricCard(
        scheme: scheme,
        icon: signal.icon,
        title: 'Signal',
        value: signal.value,
        accent: signal.color,
      ),
      _buildMetricCard(
        scheme: scheme,
        icon: battery.icon,
        title: 'Battery',
        value: battery.value,
        accent: battery.color,
      ),
      if (device.wiredAlarm.isNotEmpty)
        _buildMetricCard(
          scheme: scheme,
          icon: Icons.notification_important_rounded,
          title: 'Wired Alarm',
          value: device.wiredAlarm,
          accent: Colors.deepPurple,
        ),
      if (device.rfAlarm.isNotEmpty)
        _buildMetricCard(
          scheme: scheme,
          icon: Icons.add_alert_rounded,
          title: 'RF Alarm',
          value: device.rfAlarm,
          accent: Colors.teal,
        ),
    ];

    // if (_zoneCount > 8)
    // {
    //   metrics.addAll([
    //
    //   ]);
    // }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 11,
        mainAxisSpacing: 11,
        childAspectRatio: 3.5,
      ),
      itemBuilder: (_, index) {
        return metrics[index];
      },
    );
  }

  Widget _buildMetricCard({
    required ColorScheme scheme,
    required IconData icon,
    required String title,
    required String value,
    required Color accent,
  }) {
    final normalizedValue = value.trim();

    final unavailable =
        normalizedValue.isEmpty ||
        normalizedValue.toLowerCase() == 'not updated';

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.48)),
        boxShadow: [
          BoxShadow(
            color: scheme.surface.commonOpacity(0.028),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: accent, size: 10),
              ),
              10.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.62),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      unavailable ? 'Not Available' : normalizedValue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w500,
                        fontSize: 10,
                        color: unavailable
                            ? scheme.onSurfaceVariant.withValues(alpha: 0.50)
                            : scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              10.horizontalSpace,
              _buildLiveIndicator(scheme, unavailable),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLiveIndicator(ColorScheme scheme, bool unavailable) {
    final color = unavailable
        ? scheme.onSurfaceVariant.withValues(alpha: 0.40)
        : Colors.green;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 5,
            width: 5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          4.horizontalSpace,
          Text(
            unavailable ? 'Offline' : 'Live',
            style: TextStyle(
              color: color,
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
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
            return _buildEmptyCard(
              scheme,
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

                return ZoneItems(
                  scheme: scheme,
                  zoneNumber: zoneNumber,
                  isLast: index == zones.length - 1,
                  isActive: zoneModel.isActive ?? true,
                  zoneModel: zoneModel,
                );
              }),
            ),
          );
        }

        if (state is ZoneError) {
          return _buildEmptyCard(
            scheme,
            icon: Icons.error_outline_rounded,
            title: 'Error loading zones',
            subtitle: state.message,
          );
        }

        return _buildEmptyCard(
          scheme,
          icon: Icons.sync_rounded,
          title: 'Sync Required',
          subtitle: 'Please sync to see zone details.',
        );
      },
    );
  }

  Widget _buildEmptyCard(
    ColorScheme scheme, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.42),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.07),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 24,
              color: scheme.primary.withValues(alpha: 0.60),
            ),
          ),
          11.verticalSpace,
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          4.verticalSpace,
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant.withValues(alpha: 0.58),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
