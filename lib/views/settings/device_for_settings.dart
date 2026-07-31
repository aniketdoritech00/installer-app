import 'package:di_cqur/constants/text_containts.dart'; // Ensure correct path
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/settings/site_settings_details.dart';
import 'package:di_cqur/views/settings/zone_setting.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:page_transition/page_transition.dart';
import '../../cubits/site/site_cubit.dart';
import 'add_device_form.dart';

class DeviceSettings extends StatefulWidget {
  const DeviceSettings({super.key});

  @override
  State<DeviceSettings> createState() => _DeviceSettingsState();
}

class _DeviceSettingsState extends State<DeviceSettings> {
  @override
  void initState() {
    super.initState();
    context.read<SiteCubit>().loadSites();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.background,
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
          'Panel Settings',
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            PageTransition(
              type: PageTransitionType.bottomToTop,
              child: const AddDeviceForm(),
            ),
          );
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
      body: BlocBuilder<SiteCubit, SiteState>(
        builder: (context, state) {
          if (state is SiteLoading) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            );
          } else if (state is SiteError) {
            return _buildErrorState(state.message, colors);
          } else if (state is SiteLoaded) {
            final enabledSites = state.sites
                .where((site) => site.isEnable == 1)
                .toList();

            if (enabledSites.isEmpty) {
              return _buildEmptyState(colors);
            }

            return ListView.builder(
              padding: const EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: 120,
              ),
              physics: const BouncingScrollPhysics(),
              itemCount: enabledSites.length,
              itemBuilder: (context, index) {
                final site = enabledSites[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: _DeviceCard(site: site),
                );
              },
            );
          } else if (state is SiteByPhoneLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.blue.commonOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.blue.commonOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add_to_home_screen_rounded,
                  size: 56,
                  color: Colors.blue,
                ),
              ),
            ),
            32.verticalSpace,
            Text(
              'No Panels Configured',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            12.verticalSpace,
            Text(
              'It looks like you haven\'t added any devices yet. Tap the button below to add your first panel.',
              style: TextStyle(
                fontSize: 15,
                color: colors.onSurfaceVariant,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            40.verticalSpace,
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message, ColorScheme colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
            16.verticalSpace,
            Text(
              'Oops! Something went wrong.',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
            8.verticalSpace,
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final dynamic site;

  const _DeviceCard({required this.site});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        // 👇 Added the border right here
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
                child: SiteSettingsDetails(site: site),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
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
                16.horizontalSpace,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        site.siteName ?? 'Unknown Panel',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: colors.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      6.verticalSpace,
                      Text(
                        "Panel Type: ${site.panelType}",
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
                8.horizontalSpace,
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.onSurfaceVariant.commonOpacity(0.4),
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
