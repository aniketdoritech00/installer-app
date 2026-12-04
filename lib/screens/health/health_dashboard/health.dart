import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/auth/repositories/user_repo.dart';
import 'package:di_cqur/screens/devices/devices_presentation.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/health/screens/health_details.dart';

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  final UserRepository userRepository = UserRepository();
  int userId = 0;

  @override
  void initState() {
    super.initState();
    _loadUser();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DeviceStatusCubit>().loadAll();
      }
    });
  }

  Future<void> _loadUser() async {
    final user = await userRepository.getFirstUser();

    if (!mounted) return;

    setState(() {
      userId = user?.id ?? 0;
    });

    debugPrint('[INIT] Loaded userId: $userId');
  }

  // PRIORITY LOGIC
  int getDevicePriority(DeviceStatus device) {
    final battery = device.battery.toLowerCase();
    final mains = device.mainsPower.toLowerCase();

    // Critical
    if (battery.contains('low')) {
      return 0;
    }

    // Moderate
    if (!mains.contains('yes') && !mains.contains('available')) {
      return 1;
    }

    // Normal
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return CustomScaffold(
      title: 'Device Health',
      showBackButton: false,
      body: BlocBuilder<DevicesDashboardCubit, DevicesDashboardState>(
        builder: (context, siteState) {
          if (siteState is DevicesDashboardLoading) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          if (siteState is DevicesDashboardError) {
            return _buildErrorState(colors, siteState.message);
          }

          if (siteState is DevicesDashboardLoaded) {
            final sites = [...siteState.sites];
            final enabledSite = sites
                .where((site) => site.isEnable == 1)
                .toList();

            if (sites.isEmpty) {
              return _buildEmptyState(
                colors: colors,
                icon: Icons.health_and_safety_outlined,
                title: 'No Devices Found',
                subtitle:
                    'Add a device to start monitoring its health and status.',
                iconColor: Colors.blue,
              );
            }

            if (enabledSite.isEmpty) {
              return _buildEmptyState(
                colors: colors,
                icon: Icons.phonelink_erase_rounded,
                title: 'No Active Devices',
                subtitle: 'Enable a device to monitor its health.',
                iconColor: Colors.orange,
              );
            }

            return BlocBuilder<DeviceStatusCubit, DeviceStatusState>(
              builder: (context, statusState) {
                Map<String, DeviceStatus> statusMap = {};

                if (statusState is DeviceStatusLoaded) {
                  final sortedList = List<DeviceStatus>.from(statusState.list)
                    ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
                  for (var s in sortedList) {
                    final key = AppUtils.cleanPhoneNumber(s.phoneNo);
                    statusMap.putIfAbsent(key, () => s);
                  }
                }
                enabledSite.sort((a, b) {
                  final aStatus =
                      statusMap[AppUtils.cleanPhoneNumber(a.simNumber)] ??
                      DeviceStatus.empty();
                  final bStatus =
                      statusMap[AppUtils.cleanPhoneNumber(b.simNumber)] ??
                      DeviceStatus.empty();

                  final priorityCompare = getDevicePriority(
                    aStatus,
                  ).compareTo(getDevicePriority(bStatus));
                  if (priorityCompare == 0) {
                    return bStatus.receivedAt.compareTo(aStatus.receivedAt);
                  }
                  return priorityCompare;
                });

                return ListView.builder(
                  padding: const EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: 12,
                    bottom: 120,
                  ),
                  physics: const BouncingScrollPhysics(),
                  itemCount: enabledSite.length,
                  itemBuilder: (context, index) {
                    final site = enabledSite[index];
                    final deviceStatus =
                        statusMap[AppUtils.cleanPhoneNumber(site.simNumber)] ??
                        DeviceStatus.empty();

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          AppSingleton.isFireGuard = AppUtils.isFireGuard(
                            site.panelType,
                          );
                          AppUtils.deviceType(site.panelType);
                          context.pushScreen(
                            HealthDetails(
                              device: deviceStatus,
                              noOfZones: site.numberOfZone,
                              siteName: site.siteName,
                              phoneNo: site.simNumber,
                              userId: userId,
                              panelType: site.panelType,
                            ),
                          );
                        },
                        child: _HealthCard(site: site, device: deviceStatus),
                      ),
                    );
                  },
                );
              },
            );
          }

          return const SizedBox();
        },
      ),
    );
  }

  Widget _buildEmptyState({
    required ColorScheme colors,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CommonContainer(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: iconColor.commonOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: CommonContainer(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: iconColor.commonOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 56, color: iconColor),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 15,
                color: colors.onSurfaceVariant,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(ColorScheme colors, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
          const SizedBox(height: 16),
          Text(
            'Error loading health data.',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(message, style: TextStyle(color: colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _HealthCard extends StatelessWidget {
  final SiteMasterModel site;
  final DeviceStatus device;

  const _HealthCard({required this.site, required this.device});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final deviceHealth = AppUtils.getDeviceStatusInfo(device);
    final dateTime = AppUtils.formatDateTimeSeparate(device.receivedAt);
    final info = AppUtils.getSystemStatusInfo(
      device.systemStatus,
      site.panelType,
    );
    return CommonContainer(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.outlineVariant.commonOpacity(0.6),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.commonOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CommonContainer(width: 6, color: deviceHealth.color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              site.siteName,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: colors.onSurfaceVariant.commonOpacity(0.5),
                            size: 24,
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
                      16.verticalSpace,
                      Divider(
                        height: 1,
                        color: colors.outlineVariant.commonOpacity(0.3),
                      ),
                      12.verticalSpace,
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 14,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            device.receivedAt == "NA" ||
                                    device.receivedAt.isEmpty
                                ? "No data received"
                                : "Updated: ${AppUtils.formatDateOnly(dateTime['date'] ?? '')} at ${dateTime['time'] ?? ''}",
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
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
    );
  }

  Widget _buildBadge(String label, IconData icon, Color color) {
    return CommonContainer(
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
