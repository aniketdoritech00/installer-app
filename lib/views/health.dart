import 'package:another_telephony/telephony.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/country_code_cleaner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:page_transition/page_transition.dart';

import '../cubits/device_status/device_status_cubit.dart';
import '../cubits/site/site_cubit.dart';
import '../db/db_model/device_status_model.dart';
import '../repository/user_repo.dart';
import '../utils/formate_date_time.dart';
import '../ui/screens/health_details/health_details.dart';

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
    Future.microtask(() {
      context.read<DeviceStatusCubit>().loadAll();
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
      body: BlocBuilder<SiteCubit, SiteState>(
        builder: (context, siteState) {
          if (siteState is SiteLoading) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          if (siteState is SiteError) {
            return _buildErrorState(colors, siteState.message);
          }

          if (siteState is SiteLoaded) {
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
                  // Step 1: sort full list by latest date
                  final sortedList = List<DeviceStatus>.from(statusState.list)
                    ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));

                  // Step 2: keep ONLY latest per phone
                  for (var s in sortedList) {
                    final key = cleanPhoneNumber(s.phoneNo);
                    statusMap.putIfAbsent(key, () => s);
                  }
                }

                // Step 3: sort sites by priority + date
                enabledSite.sort((a, b) {
                  final aStatus =
                      statusMap[cleanPhoneNumber(a.simNumber)] ??
                      DeviceStatus.empty();
                  final bStatus =
                      statusMap[cleanPhoneNumber(b.simNumber)] ??
                      DeviceStatus.empty();

                  final priorityCompare = getDevicePriority(
                    aStatus,
                  ).compareTo(getDevicePriority(bStatus));

                  // If same priority → sort by latest date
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
                        statusMap[cleanPhoneNumber(site.simNumber)] ??
                        DeviceStatus.empty();

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.push(
                            context,
                            PageTransition(
                              type: PageTransitionType.rightToLeft,
                              child: HealthDetails(
                                device: deviceStatus,
                                noOfZones: site.numberOfZone,
                                siteName: site.siteName,
                                phoneNo: site.simNumber,
                                userId: userId,
                              ),
                            ),
                          );
                        },
                        child: _HealthCard(
                          siteName: site.siteName,
                          simNumber: site.simNumber,
                          device: deviceStatus,
                        ),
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

  // ---------------------------------------------------------------------------
  // UI Helpers
  // ---------------------------------------------------------------------------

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
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.15),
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

// -----------------------------------------------------------------------------
// Premium Health Card
// -----------------------------------------------------------------------------

class _HealthCard extends StatelessWidget {
  final String siteName;
  final String simNumber;
  final DeviceStatus device;

  const _HealthCard({
    Key? key,
    required this.simNumber,
    required this.siteName,
    required this.device,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final deviceHealth = getDeviceStatusInfo(device);
    final dateTime = formatDateTimeSeparate(device.receivedAt);
    final info = getSystemStatusInfo(device.systemStatus);

    return Container(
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
              // Colored Left Border Indicator based on Health Priority
              Container(width: 6, color: deviceHealth.color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Title & Arrow
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              siteName,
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

                      const SizedBox(height: 12),

                      // Status Badges (Pills)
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

                      const SizedBox(height: 16),
                      Divider(
                        height: 1,
                        color: colors.outlineVariant.commonOpacity(0.3),
                      ),
                      const SizedBox(height: 12),

                      // Footer: Timestamp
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
                                : "Updated: ${formatDateOnly(dateTime['date'] ?? '')} at ${dateTime['time'] ?? ''}",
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

// -----------------------------------------------------------------------------
// Helper Functions & Models (Kept Intact)
// -----------------------------------------------------------------------------

SystemStatusInfo getSystemStatusInfo(String status) {
  final upperStatus = status.toUpperCase().trim();

  if (upperStatus.contains('ARMED:')) {
    return SystemStatusInfo(
      label: 'Armed',
      color: Colors.red,
      icon: Icons.lock,
      description: 'System is armed',
    );
  }
  if (upperStatus.contains('DISARMED')) {
    return SystemStatusInfo(
      label: 'Disarmed',
      color: Colors.green,
      icon: Icons.lock_open,
      description: 'System is disarmed',
    );
  }
  if (upperStatus.contains('PANIC')) {
    return SystemStatusInfo(
      label: 'Panic',
      color: Colors.deepOrange,
      icon: Icons.warning,
      description: 'Emergency triggered',
    );
  }
  if (upperStatus.contains('RESET')) {
    return SystemStatusInfo(
      label: 'Reset',
      color: Colors.blue,
      icon: Icons.restart_alt,
      description: 'System reset recently',
    );
  }

  return SystemStatusInfo(
    label: 'Unknown',
    color: Colors.grey,
    icon: Icons.help_outline,
    description: 'Unknown status',
  );
}

class SystemStatusInfo {
  final String label;
  final Color color;
  final IconData icon;
  final String description;

  SystemStatusInfo({
    required this.label,
    required this.color,
    required this.icon,
    required this.description,
  });
}

DeviceStatusInfo getDeviceStatusInfo(DeviceStatus device) {
  final battery = device.battery.toLowerCase();
  final mains = device.mainsPower.toLowerCase();

  // Critical → battery low
  if (battery.contains('low')) {
    return DeviceStatusInfo(
      label: 'Critical',
      color: Colors.red,
      description: 'Battery is low',
      icon: Icons.battery_alert_rounded,
    );
  }

  // Moderate → mains power not available
  if (!mains.contains('yes') && !mains.contains('available')) {
    if (device.mainsPower == "NA") {
      return DeviceStatusInfo(
        label: 'Offline',
        color: Colors.grey,
        description: 'No data',
        icon: Icons.cloud_off_rounded,
      );
    }
    return DeviceStatusInfo(
      label: 'Moderate',
      color: Colors.orange,
      description: 'Running on backup power',
      icon: Icons.power_off_rounded,
    );
  }

  // Normal
  return DeviceStatusInfo(
    label: 'Healthy',
    color: Colors.green,
    description: 'System operating normally',
    icon: Icons.health_and_safety_rounded,
  );
}

class DeviceStatusInfo {
  final String label;
  final Color color;
  final String description;
  final IconData icon;

  DeviceStatusInfo({
    required this.label,
    required this.color,
    required this.description,
    required this.icon,
  });
}
