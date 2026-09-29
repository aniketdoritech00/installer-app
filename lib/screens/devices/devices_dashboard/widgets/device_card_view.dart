import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';
import 'package:di_cqur/data/models/common_model.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';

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
  bool _pressed = false;
  String _statusMessage = '';
  DeviceStatus? _latestDevice;
  StreamSubscription? _alarmSub;

  SiteMasterModel get site => widget.site;

  @override
  void initState() {
    super.initState();
    _loadStatus();
    _alarmSub = AlarmEventNotifier.onAlarmEvent.listen((_) {
      if (mounted) {
        _loadStatus();
      }
    });
  }

  @override
  void didUpdateWidget(covariant DeviceCardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.site.simNumber != widget.site.simNumber) {
      _loadStatus();
    }
  }

  @override
  void dispose() {
    _alarmSub?.cancel();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    String status = '';
    DeviceStatus? latest;
    try {
      latest = await DeviceStatusRepository().getLatestByPhone(site.simNumber);
      if (latest != null) {
        final isFire = AppUtils.isFireGuard(site.panelType);
        if (isFire) {
          final isHealthy = AppUtils.isFireGuardDeviceHealthy(latest);
          status = isHealthy ? 'Healthy' : 'Unhealthy';
        } else {
          status = latest.systemStatus.isNotEmpty
              ? latest.systemStatus
              : (latest.fireSystem.isNotEmpty ? latest.fireSystem : '');
        }
      }
    } catch (e) {
      debugPrint("Error loading latest device status for card: $e");
    }

    if (status.isEmpty) {
      final normalized = AppPreferences.normalizePhone(site.simNumber);
      status = await AppPreferences.getSystemStatus(normalized);
    }

    if (!mounted) return;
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

    SystemStatusInfo statuses = AppUtils.getSystemStatusInfo(
      _statusMessage,
      site.panelType,
      device: _latestDevice,
    );

    return BlocListener<ControlCubit, ControlState>(
      listenWhen: (prev, curr) =>
          curr.lastUpdatedPhone ==
          AppPreferences.normalizePhone(site.simNumber),
      listener: (context, state) => _loadStatus(),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.decelerate,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: scheme.surface,
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.4),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(alpha: 0.04),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              splashColor: scheme.primary.withValues(alpha: 0.08),
              highlightColor: scheme.primary.withValues(alpha: 0.04),
              onTapDown: (_) => setState(() => _pressed = true),
              onTapCancel: () => setState(() => _pressed = false),
              onTapUp: (_) => setState(() => _pressed = false),
              onTap: () => _openControlScreen(context),
              child: Padding(
                padding: const EdgeInsetsGeometry.fromLTRB(10, 10, 0, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildDeviceAvatar(
                      scheme,
                      textTheme,
                      userId,
                      AppUtils.deviceLogo(site.panelType),
                    ),
                    5.horizontalSpace,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MarqueeTextView(
                            text: deviceName,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Row(
                            children: [
                              Flexible(
                                child: MarqueeTextView(
                                  text: panelType,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              4.horizontalSpace,
                              Text(
                                '•',
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.outline,
                                ),
                              ),
                              4.horizontalSpace,
                              Text(
                                "ID: $userId",
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant.withValues(
                                    alpha: 0.8,
                                  ),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          2.verticalSpace,
                        ],
                      ),
                    ),
                    5.horizontalSpace,
                    _buildStatusBadge(scheme, textTheme, statuses),
                    _buildMoreActionsMenu(scheme),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeviceAvatar(
    ColorScheme scheme,
    TextTheme textTheme,
    String userId,
    String logoAssets,
  ) {
    return SizedBox(
      height: 60,
      width: 60,
      child: Padding(
        padding: 5.all,
        child: CustomImageLoadWidget(imageUrl: logoAssets),
      ),
    );
  }

  Widget _buildStatusBadge(
    ColorScheme scheme,
    TextTheme textTheme,
    SystemStatusInfo info,
  ) {
    final statusColor = info.color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: statusColor,
              boxShadow: [
                BoxShadow(
                  color: statusColor.withValues(alpha: 0.4),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          6.horizontalSpace,
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              info.label.toUpperCase(),
              style: textTheme.labelSmall?.copyWith(
                fontSize: 7,
                fontWeight: FontWeight.w800,
                color: statusColor,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoreActionsMenu(ColorScheme scheme) {
    final isUser = AppUtils.isUser;
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.hardEdge,
      child: PopupMenuButton<String>(
        icon: Icon(
          Icons.more_vert_rounded,
          size: 22,
          color: scheme.onSurfaceVariant,
        ),
        tooltip: 'Device Options',
        color: scheme.surface,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
          PopupMenuItem(
            value: 'edit',
            child: Row(
              children: [
                Icon(Icons.edit_outlined, size: 18, color: scheme.primary),
                10.horizontalSpace,
                const Text('Edit Device'),
              ],
            ),
          ),
          if (!isUser)
            PopupMenuItem(
              value: 'disable',
              child: Row(
                children: [
                  Icon(Icons.block_rounded, size: 18, color: scheme.tertiary),
                  10.horizontalSpace,
                  const Text('Disable Device'),
                ],
              ),
            ),
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: scheme.error,
                ),
                10.horizontalSpace,
                Text('Delete', style: TextStyle(color: scheme.error)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openControlScreen(BuildContext context) async {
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
    _loadStatus();
  }

  String _value(dynamic value, String fallback) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }
}
