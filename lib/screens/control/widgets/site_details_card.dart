import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/ui_extensions.dart';
import 'package:di_cqur/data/models/common_model.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/health/screens/health_details.dart';

class SiteDetailsCard extends StatefulWidget {
  final ColorScheme colors;
  final SiteMasterModel site;
  final String deviceName;
  final DeviceStatus? deviceStatus;
  final SystemStatusInfo? systemStatusInfo;

  const SiteDetailsCard({
    super.key,
    required this.colors,
    required this.site,
    required this.deviceName,
    this.deviceStatus,
    this.systemStatusInfo,
  });

  @override
  State<SiteDetailsCard> createState() => _SiteDetailsCardState();
}

class _SiteDetailsCardState extends State<SiteDetailsCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 120),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.98,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.deviceStatus ?? DeviceStatus.empty();
    final receivedAt = status.receivedAt.trim();
    final hasReceivedAt =
        receivedAt.isNotEmpty &&
        receivedAt.toUpperCase() != 'NA' &&
        receivedAt.toUpperCase() != 'N/A' &&
        receivedAt.toUpperCase() != 'NOT RECEIVED';
    final isFire = AppUtils.isFireGuard(widget.site.panelType);

    final info = AppUtils.getSystemStatusInfo(
      status.systemStatus,
      widget.site.panelType,
      device: status,
    );

    final deviceHealth = AppUtils.getDeviceStatusInfo(status);
    final statusColor = info.color;

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: CommonContainer(
          width: double.infinity,
          decoration: BoxDecoration(
            color: widget.colors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: widget.colors.outlineVariant.commonOpacity(0.2),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.colors.shadow.commonOpacity(0.04),
                blurRadius: 24,
                spreadRadius: 0,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: statusColor.commonOpacity(0.06),
                blurRadius: 16,
                spreadRadius: -4,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                splashColor: statusColor.commonOpacity(0.08),
                highlightColor: statusColor.commonOpacity(0.04),
                onTap: () {
                  HapticFeedback.lightImpact();
                  AppSingleton.isFireGuard = isFire;
                  AppUtils.deviceType(widget.site.panelType);
                  context.pushScreen(
                    HealthDetails(
                      device: status,
                      noOfZones: widget.site.numberOfZone,
                      siteName: widget.site.siteName,
                      phoneNo: widget.site.simNumber,
                      userId: 0,
                      panelType: widget.site.panelType,
                    ),
                  );
                },
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      child: CommonContainer(
                        width: 6,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              statusColor,
                              statusColor.commonOpacity(0.5),
                            ],
                          ),
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Header Row
                            Row(
                              children: [
                                Expanded(
                                  child: MarqueeTextView(
                                    widget.deviceName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                8.horizontalSpace,
                                CommonContainer(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: widget.colors.onSurfaceVariant
                                        .commonOpacity(0.06),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 12,
                                    color: widget.colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            12.verticalSpace,
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (isFire)
                                  _buildModernBadge(
                                    info.label,
                                    info.icon,
                                    info.color,
                                  )
                                else ...[
                                  _buildModernBadge(
                                    info.label,
                                    info.icon,
                                    info.color,
                                  ),
                                  _buildModernBadge(
                                    deviceHealth.label,
                                    deviceHealth.icon,
                                    deviceHealth.color,
                                  ),
                                ],
                              ],
                            ),
                            14.verticalSpace,
                            context.divider(
                              height: 1,
                              thickness: 1,
                              opacity: 0.2,
                            ),
                            12.verticalSpace,
                            if (widget.deviceStatus != null)
                              Row(
                                children: [
                                  Icon(
                                    Icons.history_rounded,
                                    size: 14,
                                    color: widget.colors.onSurfaceVariant
                                        .commonOpacity(0.6),
                                  ),
                                  6.horizontalSpace,
                                  Expanded(
                                    child: Text(
                                      !hasReceivedAt
                                          ? "No data received"
                                          : "Updated ${AppDateTimeUtils.formatRelative(receivedAt)}",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: widget.colors.onSurfaceVariant
                                            .commonOpacity(0.7),
                                        letterSpacing: -0.2,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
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
    );
  }

  Widget _buildModernBadge(String label, IconData icon, Color color) {
    return CommonContainer(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.commonOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.commonOpacity(0.18), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          5.horizontalSpace,
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
