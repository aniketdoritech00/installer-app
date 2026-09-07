import 'package:di_cqur/db/db_model/create_site_model.dart';
import 'package:di_cqur/db/db_model/device_status_model.dart';
import 'package:di_cqur/model/common_model.dart';
import 'package:di_cqur/ui/screens/health_details/health_details.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/ui_extensions.dart';

class SiteDetailsCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final status = deviceStatus ?? DeviceStatus.empty();
    final deviceHealth = AppUtils.getDeviceStatusInfo(status);
    final dateTime = AppUtils.formatDateTimeSeparate(status.receivedAt);
    final info = AppUtils.getSystemStatusInfo(status.systemStatus);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            PageTransition(
              type: PageTransitionType.rightToLeft,
              child: HealthDetails(
                device: status,
                noOfZones: site.numberOfZone,
                siteName: site.siteName,
                phoneNo: site.simNumber,
                userId: 0,
              ),
            ),
          );

          // Add navigation here when required.
        },

        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.outlineVariant.commonOpacity(0.3)),
            boxShadow: [
              BoxShadow(
                color: colors.shadow.commonOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 5, color: const Color(0xFF10B981)),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  deviceName,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: colors.onSurface,
                                    letterSpacing: -0.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: colors.onSurfaceVariant.commonOpacity(
                                    0.05,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          12.verticalSpace,
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _buildBadge(info.label, info.icon, info.color),
                              _buildBadge(
                                deviceHealth.label,
                                deviceHealth.icon,
                                deviceHealth.color,
                              ),
                            ],
                          ),
                          14.verticalSpace,
                          context.divider(opacity: 0.35),
                          10.verticalSpace,
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 13,
                                color: colors.onSurfaceVariant.commonOpacity(
                                  0.7,
                                ),
                              ),
                              6.horizontalSpace,
                              Expanded(
                                child: Text(
                                  status.receivedAt == "NA" ||
                                          status.receivedAt.isEmpty
                                      ? "No data received"
                                      : "Updated: ${AppUtils.formatDateOnly(dateTime['date'] ?? '')} at ${dateTime['time'] ?? ''}",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: colors.onSurfaceVariant
                                        .commonOpacity(0.8),
                                    letterSpacing: -0.1,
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
    );
  }

  Widget _buildBadge(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.commonOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.commonOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
