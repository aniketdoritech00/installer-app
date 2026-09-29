import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/devices/devices_dashboard/widgets/device_card_view.dart';
import 'package:di_cqur/screens/devices/devices_dashboard/widgets/device_dashboard_header.dart';
import 'package:di_cqur/screens/devices/devices_dashboard/widgets/device_empty_state.dart';
import 'package:di_cqur/screens/devices/devices_dashboard/widgets/device_settings_bottom_sheet.dart';
import 'package:di_cqur/screens/devices/devices_presentation.dart';

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  DevicesDashboardCubit get _siteCubit => context.read<DevicesDashboardCubit>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _siteCubit.loadSites();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return BlocBuilder<DevicesDashboardCubit, DevicesDashboardState>(
      builder: (context, state) {
        final isBiometricEnabled = (state is DevicesDashboardLoaded)
            ? state.isBiometricEnabled
            : false;
        return CustomScaffold(
          title: 'Devices',
          showBackButton: false,
          actions: [
            IconButton(
              onPressed: () {
                showDeviceSettingsBottomSheet(
                  context: context,
                  isBiometricEnabled: isBiometricEnabled,
                  onBiometricChanged: (value) {
                    _siteCubit.updateBiometricStatus(value);
                  },
                );
              },
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.primary.commonOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.primary.commonOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Icon(
                  Icons.settings_rounded,
                  color: colors.primary,
                  size: 20,
                ),
              ),
              tooltip: 'Settings',
            ),
            8.horizontalSpace,
          ],
          body: _buildBody(state, colors),
          floatingActionButton: _buildAddDeviceButton(colors),
        );
      },
    );
  }

  Widget _buildBody(DevicesDashboardState state, ColorScheme colors) {
    if (state is DevicesDashboardLoading) {
      return const _DeviceLoadingState();
    }

    if (state is DevicesDashboardError) {
      return DeviceErrorState(onRetry: () => _siteCubit.loadSites());
    }

    if (state is DevicesDashboardLoaded) {
      return _buildDeviceContent(colors: colors, state: state);
    }

    return const _DeviceLoadingState();
  }

  Widget _buildDeviceContent({
    required ColorScheme colors,
    required DevicesDashboardLoaded state,
  }) {
    if (state.sites.isEmpty) {
      return DeviceEmptyState(
        icon: Icons.devices_other_rounded,
        title: 'No Devices Yet',
        subtitle:
            'Add your first device to start monitoring and controlling it.',
        iconColor: colors.primary,
      );
    }

    final enabledSites = state.enabledSites;

    if (enabledSites.isEmpty) {
      return DeviceEmptyState(
        icon: Icons.phonelink_erase_rounded,
        title: 'No Active Devices',
        subtitle:
            'All your devices are currently disabled. Enable a device to continue.',
        iconColor: colors.tertiary,
      );
    }

    return RefreshIndicator(
      color: colors.primary,
      backgroundColor: colors.surface,
      onRefresh: () => _siteCubit.loadSites(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
        children: [
          DeviceDashboardHeader(
            totalCount: state.totalCount,
            activeCount: state.activeCount,
          ),
          AppAnimatedListView(
            itemCount: enabledSites.length,
            shrinkWrap: true,
            padding: 15.vertical,
            physics: const NeverScrollableScrollPhysics(),
            animationType: ListAnimationType.slideUp,
            separatorBuilder: (context, index) => 10.verticalSpace,
            itemBuilder: (context, index) {
              var site = enabledSites[index];
              return DeviceCardView(
                site: site,
                onEdit: () => _siteCubit.openEditDevice(context, site),
                onDisable: () {
                  HapticFeedback.mediumImpact();
                  _siteCubit.disableDevice(site.simNumber);
                },
                onDelete: () => _siteCubit.handleDeleteDevice(context, site),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAddDeviceButton(ColorScheme colors) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 78),
      child: Material(
        color: colors.primary,
        borderRadius: BorderRadius.circular(18),
        elevation: 4,
        shadowColor: colors.primary.commonOpacity(0.28),
        child: InkWell(
          onTap: () => _siteCubit.openAddDevice(context),
          borderRadius: BorderRadius.circular(18),
          splashColor: colors.onPrimary.commonOpacity(0.12),
          highlightColor: colors.onPrimary.commonOpacity(0.06),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 21, color: colors.onPrimary),
                7.horizontalSpace,
                Text(
                  AppSingleton.addDeviceTitle,
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeviceLoadingState extends StatelessWidget {
  const _DeviceLoadingState();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: colors.primary,
            ),
          ),
          14.verticalSpace,
          Text(
            'Loading devices...',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
