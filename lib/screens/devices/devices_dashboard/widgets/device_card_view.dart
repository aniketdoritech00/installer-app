import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';
import 'package:di_cqur/data/models/common_model.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';

class DeviceCardView extends StatefulWidget {
  final SiteMasterModel site;
  final VoidCallback onEdit;
  final VoidCallback onDisable;
  final VoidCallback onDelete;

  const DeviceCardView({
    super.key,
    required this.site,
    required this.onEdit,
    required this.onDisable,
    required this.onDelete,
  });

  @override
  State<DeviceCardView> createState() => _DeviceCardViewState();
}

class _DeviceCardViewState extends State<DeviceCardView> {
  static const double _radius = 16;

  final DeviceStatusRepository _statusRepo = DeviceStatusRepository();

  bool _pressed = false;
  String _statusMessage = '';
  DeviceStatus? _latestDevice;
  StreamSubscription? _alarmSub;

  int _loadToken = 0;

  SiteMasterModel get site => widget.site;

  @override
  void initState() {
    super.initState();
    _loadStatus();
    _alarmSub = AlarmEventNotifier.onAlarmEvent.listen((_) {
      if (mounted) _loadStatus();
    });
  }

  @override
  void didUpdateWidget(covariant DeviceCardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.site.simNumber != widget.site.simNumber ||
        oldWidget.site.panelType != widget.site.panelType) {
      _loadStatus();
    }
  }

  @override
  void dispose() {
    _alarmSub?.cancel();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    final token = ++_loadToken;
    String status = '';
    DeviceStatus? latest;

    try {
      latest = await _statusRepo.getLatestByPhone(site.simNumber);
      if (latest != null) {
        if (AppUtils.isFireGuard(site.panelType)) {
          status = AppUtils.isFireGuardDeviceHealthy(latest)
              ? 'Healthy'
              : 'Unhealthy';
        } else if (latest.systemStatus.isNotEmpty) {
          status = latest.systemStatus;
        } else if (latest.fireSystem.isNotEmpty) {
          status = latest.fireSystem;
        }
      }
    } catch (e) {
      debugPrint('Error loading latest device status for card: $e');
    }

    if (status.isEmpty) {
      final normalized = AppPreferences.normalizePhone(site.simNumber);
      status = await AppPreferences.getSystemStatus(normalized);
    }

    if (!mounted || token != _loadToken) return;
    setState(() {
      _latestDevice = latest;
      _statusMessage = status;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final deviceName = _value(site.siteName, 'Unknown Device');
    final panelType = _value(site.panelType, 'Unknown');
    final userId = _value(site.panelUserID, 'N/A');

    final SystemStatusInfo statuses = AppUtils.getSystemStatusInfo(
      _statusMessage,
      site.panelType,
      device: _latestDevice,
    );
    final statusColor = statuses.color;

    return BlocListener<DeviceStatusCubit, DeviceStatusState>(
      listenWhen: (prev, curr) =>
          curr is DeviceStatusLoaded &&
          curr.lastUpdatedPhone ==
              AppPreferences.normalizePhone(site.simNumber),
      listener: (context, state) => _loadStatus(),
      child: BlocListener<ControlCubit, ControlState>(
        listenWhen: (prev, curr) =>
            curr.lastUpdatedPhone ==
            AppPreferences.normalizePhone(site.simNumber),
        listener: (context, state) => _loadStatus(),
        child: Semantics(
          button: true,
          label: '$deviceName, $panelType, ID $userId, ${statuses.label}',
          child: AnimatedScale(
            scale: _pressed ? 0.98 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_radius),
                boxShadow: [
                  BoxShadow(
                    color: statusColor.commonOpacity(0.1),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: scheme.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_radius),
                  side: BorderSide(
                    color: scheme.outlineVariant.commonOpacity(0.5),
                  ),
                ),
                child: InkWell(
                  splashColor: scheme.primary.commonOpacity(0.08),
                  highlightColor: scheme.primary.commonOpacity(0.04),
                  onHighlightChanged: (v) {
                    if (_pressed != v) setState(() => _pressed = v);
                  },
                  onTap: () => _openControlScreen(context),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 5,
                          color: statusColor,
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 15, 4, 15),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                _buildDeviceAvatar(
                                  scheme,
                                  AppUtils.deviceLogo(site.panelType),
                                ),
                                12.horizontalSpace,
                                Expanded(
                                  child: _buildInfo(
                                    scheme,
                                    textTheme,
                                    deviceName,
                                    panelType,
                                    userId,
                                    statuses,
                                  ),
                                ),
                                _buildMoreActionsMenu(scheme),
                                10.horizontalSpace,
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfo(
    ColorScheme scheme,
    TextTheme textTheme,
    String deviceName,
    String panelType,
    String userId,
    SystemStatusInfo statuses,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            MarqueeTextView(
              deviceName,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
                letterSpacing: -0.2,
              ),
            ),
            10.horizontalSpace,
            _buildStatusBadge(textTheme, statuses),
          ],
        ),
        6.verticalSpace,
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _buildInfoChip(
              scheme,
              textTheme,
              icon: Icons.memory_rounded,
              text: panelType,
            ),
            _buildInfoChip(
              scheme,
              textTheme,
              icon: Icons.tag_rounded,
              text: userId,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDeviceAvatar(ColorScheme scheme, String logoAssets) {
    return CustomImageLoadWidget(imageUrl: logoAssets, height: 50);
  }

  Widget _buildInfoChip(
    ColorScheme scheme,
    TextTheme textTheme, {
    required IconData icon,
    required String text,
  }) {
    return CommonContainer(
      constraints: const BoxConstraints(maxWidth: 140),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.commonOpacity(0.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: scheme.onSurfaceVariant),
          2.horizontalSpace,
          Flexible(
            child: MarqueeTextView(
              text,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(TextTheme textTheme, SystemStatusInfo info) {
    final statusColor = info.color;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: statusColor.commonOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CommonContainer(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: statusColor,
              boxShadow: [
                BoxShadow(
                  color: statusColor.commonOpacity(0.5),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          6.horizontalSpace,
          Text(
            info.label.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              fontSize: 8,
              fontWeight: FontWeight.w800,
              color: statusColor,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoreActionsMenu(ColorScheme scheme) {
    final isUser = AppUtils.isUser;

    return PopupMenuButton<String>(
      tooltip: 'Device Options',
      borderRadius: BorderRadius.circular(30),
      elevation: 10,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: CommonContainer(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.surfaceContainerHighest.commonOpacity(0.6),
        ),
        child: Icon(
          Icons.more_vert_rounded,
          size: 16,
          color: scheme.onSurfaceVariant,
        ),
      ),
      onSelected: (value) {
        HapticFeedback.selectionClick();
        switch (value) {
          case 'edit':
            widget.onEdit();
            break;
          case 'disable':
            widget.onDisable();
            break;
          case 'delete':
            widget.onDelete();
            break;
        }
      },
      itemBuilder: (context) => [
        _menuItem(
          value: 'edit',
          icon: Icons.edit_outlined,
          label: 'Edit Device',
          color: scheme.primary,
        ),
        if (!isUser)
          _menuItem(
            value: 'disable',
            icon: Icons.block_rounded,
            label: 'Disable Device',
            color: scheme.tertiary,
          ),
        const PopupMenuDivider(height: 1),
        _menuItem(
          value: 'delete',
          icon: Icons.delete_outline_rounded,
          label: 'Delete',
          color: scheme.error,
          tintLabel: true,
        ),
      ],
    );
  }

  PopupMenuItem<String> _menuItem({
    required String value,
    required IconData icon,
    required String label,
    required Color color,
    bool tintLabel = false,
  }) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          5.horizontalSpace,
          CommonContainer(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.commonOpacity(0.06),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          12.horizontalSpace,
          Text(label, style: tintLabel ? TextStyle(color: color) : null),
        ],
      ),
    );
  }

  Future<void> _openControlScreen(BuildContext context) async {
    HapticFeedback.selectionClick();
    AppSingleton.isFireGuard = AppUtils.isFireGuard(site.panelType);
    AppUtils.deviceType(site.panelType);

    await context.pushNamed(
      AppRouteNames.control,
      extra: ScreenArgs(
        site: site,
        simNumber: site.simNumber,
        deviceName: site.siteName,
      ),
    );

    if (mounted) _loadStatus();
  }

  String _value(dynamic value, String fallback) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }
}
