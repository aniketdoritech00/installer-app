import 'package:di_cqur/constants/text_constants.dart';
import 'package:di_cqur/cubits/site/site_cubit.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/ui/screens/control_panel/control_screen.dart';
import 'package:di_cqur/views/settings/add_device_form.dart';

class DisabledDevices extends StatefulWidget {
  const DisabledDevices({super.key});

  @override
  State<DisabledDevices> createState() => _DisabledDevicesState();
}

class _DisabledDevicesState extends State<DisabledDevices> {
  @override
  void initState() {
    super.initState();
    context.read<SiteCubit>().loadSites();
  }

  Future<void> updateDeviceStatus(String mobile, int isEnable) async {
    context.read<SiteCubit>().updateDeviceStatus(mobile, isEnable);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.background, // Premium background
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: colors.onSurface,
            size: 22,
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Disabled Devices',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
            letterSpacing: 0.5,
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
      ),
      body: BlocBuilder<SiteCubit, SiteState>(
        builder: (context, state) {
          debugPrint("Disabled Devices state: $state");

          if (state is SiteLoading) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          } else if (state is SiteError) {
            return _buildErrorState(colors);
          } else if (state is SiteLoaded) {
            final sites = state.sites;
            final disabledSites = sites
                .where((site) => site.isEnable == 0)
                .toList();

            if (sites.isEmpty) {
              return _buildEmptyState(
                colors: colors,
                icon: Icons.add_to_home_screen_rounded,
                title: 'No Devices Found',
                subtitle:
                    'You haven\'t added any devices yet. Tap below to get started.',
                iconColor: Colors.blue,
              );
            }

            if (disabledSites.isEmpty && sites.isNotEmpty) {
              return _buildEmptyState(
                colors: colors,
                icon: Icons.check_circle_outline_rounded,
                title: 'All Clear!',
                subtitle:
                    'You currently have no disabled devices. All your panels are active.',
                iconColor: Colors.green,
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: 140,
              ),
              physics: const BouncingScrollPhysics(),
              itemCount: disabledSites.length,
              itemBuilder: (context, index) {
                final site = disabledSites[index];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: _DisabledDeviceCard(
                    site: site,
                    onEnable: () {
                      HapticFeedback.heavyImpact();
                      updateDeviceStatus(site.simNumber, 1);
                    },
                  ),
                );
              },
            );
          } else if (state is SiteByPhoneLoaded) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          }

          return const Center(child: CircularProgressIndicator(strokeWidth: 3));
        },
      ),
      floatingActionButton: BlocBuilder<SiteCubit, SiteState>(
        builder: (context, state) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: FloatingActionButton.extended(
              onPressed: () {
                HapticFeedback.selectionClick();
                Navigator.push(
                  context,
                  PageTransition(
                    type: PageTransitionType.bottomToTop,
                    child: const AddDeviceForm(),
                  ),
                ).then((_) {
                  context.read<SiteCubit>().loadSites();
                });
              },
              elevation: 4,
              backgroundColor: Colors.blue.shade600,
              icon: const Icon(Icons.add_circle_outline, color: Colors.white),
              label: Text(
                TextConstants.add_device_form_title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          );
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
                color: iconColor.commonOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: iconColor.commonOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 56, color: iconColor),
              ),
            ),
            32.verticalSpace,
            Text(
              title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            12.verticalSpace,
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 15,
                color: colors.onSurfaceVariant,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            60.verticalSpace,
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(ColorScheme colors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
          16.verticalSpace,
          Text(
            'Something went wrong.',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Premium Disabled Device Card
// -----------------------------------------------------------------------------

class _DisabledDeviceCard extends StatelessWidget {
  final dynamic
  site; // Replace 'dynamic' with your actual 'Site' model type if needed
  final VoidCallback onEnable;

  const _DisabledDeviceCard({required this.site, required this.onEnable});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.push(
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
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Slate/Grey Gradient Icon Container (Indicates Disabled State)
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.grey.shade400, Colors.grey.shade600],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.router_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),

                16.horizontalSpace,

                // Text Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              site.siteName ?? 'Unknown Device',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // Disabled Status Indicator Badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.commonOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                4.horizontalSpace,
                                const Text(
                                  'Disabled',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      6.verticalSpace,
                      Text(
                        "Panel: ${site.panelType}",
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      2.verticalSpace,
                      Text(
                        "User ID: ${site.panelUserID}",
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.onSurfaceVariant.commonOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),

                12.horizontalSpace,

                // Action Button (Restore/Enable)
                _buildActionButton(
                  icon: Icons.restart_alt_outlined, // or check_circle_rounded
                  color: Colors.green,
                  onTap: onEnable,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.commonOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
      ),
    );
  }
}
