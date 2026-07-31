import 'package:di_cqur/constants/text_containts.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/control_screen.dart';
import 'package:di_cqur/views/settings/add_device_form.dart';
// import 'package:di_cqur/widget/floating_action_button.dart'; // No longer needed
// import 'package:di_cqur/widget/headings.dart'; // Replaced with native styling
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:page_transition/page_transition.dart';

import '../cubits/site/site_cubit.dart';

class Devices extends StatefulWidget {
  const Devices({super.key});

  @override
  State<Devices> createState() => _DevicesState();
}

class _DevicesState extends State<Devices> {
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
      backgroundColor: colors.background, // Matches premium aesthetic
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          'Devices',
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
          debugPrint("Devices state: $state");

          if (state is SiteLoading) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 3));
          } else if (state is SiteError) {
            return _buildErrorState(colors);
          } else if (state is SiteLoaded) {
            final sites = state.sites;
            final enabledSites = sites.where((site) => site.isEnable == 1).toList();

            if (sites.isEmpty) {
              return _buildEmptyState(
                colors: colors,
                icon: Icons.add_to_home_screen_rounded,
                title: 'No Devices Found',
                subtitle: 'You haven\'t added any devices yet. Tap below to get started.',
              );
            }

            if (enabledSites.isEmpty && sites.isNotEmpty) {
              return _buildEmptyState(
                colors: colors,
                icon: Icons.phonelink_erase_rounded,
                title: 'No Active Devices',
                subtitle: 'All your devices are currently disabled. Please enable a device to control it.',
                iconColor: Colors.orange,
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 140),
              physics: const BouncingScrollPhysics(),
              itemCount: enabledSites.length,
              itemBuilder: (context, index) {
                final site = enabledSites[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: _DeviceCard(
                    site: site,
                    onEdit: () {
                      HapticFeedback.selectionClick();
                      Navigator.push(
                        context,
                        PageTransition(
                          type: PageTransitionType.rightToLeft,
                          child: AddDeviceForm(
                            isEdit: true,
                            site: site,
                            phone: site.simNumber,
                          ),
                        ),
                      ).then((_) {
                        context.read<SiteCubit>().loadSites();
                      });
                    },
                    onDisable: () {
                      HapticFeedback.heavyImpact();
                      updateDeviceStatus(site.simNumber, 0);
                    },
                  ),
                );
              },
            );
          } else if (state is SiteByPhoneLoaded) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 3));
          }

          return const Center(child: CircularProgressIndicator(strokeWidth: 3));
        },
      ),
      floatingActionButton: BlocBuilder<SiteCubit, SiteState>(
        builder: (context, state) {
          // Adjusted padding to match your original bottom spacing requirement
          return Padding(
            padding: const EdgeInsets.only(bottom: 80),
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
    Color iconColor = Colors.blue,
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
                child: Icon(
                  icon,
                  size: 56,
                  color: iconColor,
                ),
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
            const SizedBox(height: 60),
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
          const SizedBox(height: 16),
          Text(
            'Something went wrong.',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors.onSurface),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Premium Custom Device Card
// -----------------------------------------------------------------------------

class _DeviceCard extends StatelessWidget {
  final dynamic site; // Replace 'dynamic' with your actual 'Site' model type if needed
  final VoidCallback onEdit;
  final VoidCallback onDisable;

  const _DeviceCard({
    required this.site,
    required this.onEdit,
    required this.onDisable,
  });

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
                // Premium Gradient Icon Container
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blue.shade400, Colors.blue.shade700],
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

                const SizedBox(width: 16),

                // Text Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        site.siteName ?? 'Unknown Device',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: colors.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Panel: ${site.panelType}",
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "User ID: ${site.panelUserID}",
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.onSurfaceVariant.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),

                // Action Buttons (Edit & Disable)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildActionButton(
                      icon: Icons.edit_rounded,
                      color: Colors.blue,
                      onTap: onEdit,
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      icon: Icons.block_rounded,
                      color: Colors.redAccent,
                      onTap: onDisable,
                    ),
                  ],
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
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.commonOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
      ),
    );
  }
}