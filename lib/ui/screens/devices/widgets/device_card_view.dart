import 'package:di_cqur/db/db_model/create_site_model.dart';
import 'package:di_cqur/model/common_model.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/ui/screens/control_panel/control_screen.dart';
import 'package:di_cqur/cubits/controls/controls_cubit.dart';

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

  SiteMasterModel get site => widget.site;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  @override
  void didUpdateWidget(covariant DeviceCardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.site.simNumber != widget.site.simNumber) {
      _loadStatus();
    }
  }

  Future<void> _loadStatus() async {
    final normalized = AppPreferences.normalizePhone(site.simNumber);
    final status = await AppPreferences.getSystemStatus(normalized);
    if (!mounted) return;
    setState(() => _statusMessage = status);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final deviceName = _value(site.siteName, 'Unknown Device');
    final panelType = _value(site.panelType, 'Unknown');
    final userId = _value(site.panelUserID, 'N/A');

    // Parse multiple statuses from the message
    final List<SystemStatusInfo> statuses = [];
    final upperMsg = _statusMessage.toUpperCase();

    if (upperMsg.contains('DISARMED')) {
      statuses.add(SystemStatusInfo(
        label: 'Disarmed',
        color: Colors.green,
        icon: Icons.lock_open_rounded,
        description: 'System is disarmed',
      ));
    }

    if (upperMsg.replaceAll('DISARMED', '').contains('ARMED')) {
      statuses.add(SystemStatusInfo(
        label: 'Armed',
        color: Colors.red,
        icon: Icons.lock_rounded,
        description: 'System is armed',
      ));
    }

    if (upperMsg.contains('PANIC')) {
      statuses.add(SystemStatusInfo(
        label: 'Panic',
        color: Colors.deepOrange,
        icon: Icons.warning_rounded,
        description: 'Emergency triggered',
      ));
    }

    if (upperMsg.contains('RESET')) {
      statuses.add(SystemStatusInfo(
        label: 'Reset',
        color: Colors.blue,
        icon: Icons.restart_alt_rounded,
        description: 'System reset recently',
      ));
    }

    // Fallback if no keywords matched but message exists
    if (statuses.isEmpty && _statusMessage.isNotEmpty) {
      statuses.add(AppUtils.getSystemStatusInfo(_statusMessage));
    }

    return BlocListener<ControlCubit, ControlState>(
      listenWhen: (prev, curr) =>
          curr.lastUpdatedPhone ==
          AppPreferences.normalizePhone(site.simNumber),
      listener: (context, state) => _loadStatus(),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: scheme.surface,
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.3),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(alpha: 0.03),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              splashColor: scheme.primary.withValues(alpha: 0.06),
              highlightColor: scheme.primary.withValues(alpha: 0.03),
              onTapDown: (_) => setState(() => _pressed = true),
              onTapCancel: () => setState(() => _pressed = false),
              onTapUp: (_) => setState(() => _pressed = false),
              onTap: () => _openControlScreen(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 2, 12),
                child: Row(
                  children: [
                    _buildDeviceAvatar(scheme),
                    12.horizontalSpace,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  deviceName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurface,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          6.verticalSpace,
                          Row(
                            children: [
                              Icon(
                                Icons.tune_rounded,
                                size: 14,
                                color: scheme.onSurfaceVariant,
                              ),
                              4.horizontalSpace,
                              Text(
                                panelType,
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: Text(
                                  '•',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.outline,
                                  ),
                                ),
                              ),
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
                        ],
                      ),
                    ),
                    6.horizontalSpace,
                    if (statuses.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: statuses
                            .map(
                              (s) => Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: _buildStatusBadge(scheme, textTheme, s),
                              ),
                            )
                            .toList(),
                      ),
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

  /// Modernized device avatar with subtle gradient and inner glow
  Widget _buildDeviceAvatar(ColorScheme scheme) {
    return Container(
      height: 48,
      width: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primaryContainer.withValues(alpha: 0.8),
            scheme.primaryContainer.withValues(alpha: 0.4),
          ],
        ),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Center(
        child: Icon(Icons.router_rounded, size: 24, color: scheme.primary),
      ),
    );
  }

  /// Pill-style compact status badge
  Widget _buildStatusBadge(
    ColorScheme scheme,
    TextTheme textTheme,
    SystemStatusInfo info,
  ) {
    final statusColor = info.color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: statusColor,
            ),
          ),
          5.horizontalSpace,
          Text(
            info.label.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: statusColor,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  /// Context menu replacement for multiple icon buttons (reduces card clutter)
  Widget _buildMoreActionsMenu(ColorScheme scheme) {
    final isUser = AppUtils.isUser;

    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.hardEdge,
      child: PopupMenuButton<String>(
        icon: Icon(
          Icons.more_vert_rounded,
          size: 20,
          color: scheme.onSurfaceVariant,
        ),
        tooltip: 'Device Options',
        color: scheme.surface,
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

    await Navigator.push(
      context,
      PageTransition(
        type: PageTransitionType.rightToLeft,
        child: ControlScreen(
          site: site,
          phoneNo: site.simNumber,
          deviceName: site.siteName,
        ),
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
