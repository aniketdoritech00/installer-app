import 'package:di_cqur/constants/text_constants.dart';
import 'package:di_cqur/cubits/site/site_cubit.dart';
import 'package:di_cqur/repository/auth_db_service.dart';
import 'package:di_cqur/ui/screens/devices/widgets/device_card_view.dart';
import 'package:di_cqur/utils/app_biometric_popup.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/auth_gateway.dart';
import 'package:di_cqur/views/settings/add_device_form.dart';

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  SiteCubit get _siteCubit => context.read<SiteCubit>();

  bool _isBiometricEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadBiometricStatus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadSites();
      }
    });
  }

  Future<void> _loadBiometricStatus() async {
    final enabled = await AuthDbService.isBiometricEnabled();
    if (mounted) {
      setState(() {
        _isBiometricEnabled = enabled;
      });
    }
  }

  Future<void> _loadSites() async {
    await _siteCubit.loadSites();
  }

  Future<void> _updateDeviceStatus(String mobile, int isEnable) async {
    await _siteCubit.updateDeviceStatus(mobile, isEnable);
  }

  Future<void> _openAddDevice() async {
    HapticFeedback.selectionClick();

    await Navigator.push(
      context,
      PageTransition(
        type: PageTransitionType.bottomToTop,
        child: const AddDeviceForm(),
      ),
    );

    if (!mounted) return;

    await _loadSites();
  }

  Future<void> _openEditDevice(dynamic site) async {
    HapticFeedback.selectionClick();

    await Navigator.push(
      context,
      PageTransition(
        type: PageTransitionType.rightToLeft,
        child: AddDeviceForm(isEdit: true, site: site, phone: site.simNumber),
      ),
    );

    if (!mounted) return;

    await _loadSites();
  }

  Future<void> _handleDelete(dynamic site) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Delete Device',
      message:
          'Are you sure you want to delete "${site.siteName}"?\n\nThis action cannot be undone.',
      cancelText: 'Cancel',
      okText: 'Delete',
      icon: Icons.delete_forever_rounded,
      primaryColor: Theme.of(context).colorScheme.error,
    );

    if (confirmed != true || !mounted) return;

    await _openDeleteVerification(site);
  }

  Future<void> _openDeleteVerification(dynamic site) async {
    await Navigator.push(
      context,
      PageTransition(
        type: PageTransitionType.rightToLeft,
        child: AuthGatewayScreen(
          key: const ValueKey('delete_verification'),
          onAuthSuccess: () async {
            if (!mounted) return;

            Navigator.of(context).pop();

            try {
              await _siteCubit.deleteSite(site.id!);

              if (!mounted) return;

              context.showSuccess('${site.siteName} deleted successfully');

              await _loadSites();
            } catch (e) {
              if (!mounted) return;
              context.showWarning('Unable to delete device');
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CustomScaffold(
      title: 'Devices',
      showBackButton: false,
      actions: [
        IconButton(
          onPressed: () {
            showBiometricSettings(
              context: context,
              isBiometricEnabled: _isBiometricEnabled,
              onBiometricChanged: (value) {
                _isBiometricEnabled = value;
                setState(() {});
              },
            );
          },
          icon: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _isBiometricEnabled
                  ? colors.primary.commonOpacity(0.12)
                  : colors.onSurfaceVariant.commonOpacity(0.08),
              shape: BoxShape.circle,
              border: Border.all(
                color: _isBiometricEnabled
                    ? colors.primary.commonOpacity(0.2)
                    : Colors.transparent,
                width: 1,
              ),
            ),
            child: Icon(
              _isBiometricEnabled
                  ? Icons.fingerprint_rounded
                  : Icons.fingerprint,
              color: _isBiometricEnabled
                  ? colors.primary
                  : colors.onSurfaceVariant.commonOpacity(0.4),
              size: 20,
            ),
          ),
          tooltip: 'Biometric Settings',
        ),
        const SizedBox(width: 8),
      ],
      body: BlocBuilder<SiteCubit, SiteState>(
        builder: (context, state) {
          if (state is SiteLoading || state is SiteByPhoneLoaded) {
            return const _DeviceLoadingState();
          }

          if (state is SiteError) {
            return _buildErrorState(colors);
          }

          if (state is SiteLoaded) {
            return _buildDeviceContent(colors: colors, sites: state.sites);
          }

          return const _DeviceLoadingState();
        },
      ),
      floatingActionButton: _buildAddDeviceButton(colors),
    );
  }

  Widget _buildDeviceContent({
    required ColorScheme colors,
    required List<dynamic> sites,
  }) {
    if (sites.isEmpty) {
      return _buildEmptyState(
        colors: colors,
        icon: Icons.devices_other_rounded,
        title: 'No Devices Yet',
        subtitle:
            'Add your first device to start monitoring and controlling it.',
        iconColor: colors.primary,
      );
    }

    final enabledSites = sites.where((site) => site.isEnable == 1).toList();

    if (enabledSites.isEmpty) {
      return _buildEmptyState(
        colors: colors,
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
      onRefresh: _loadSites,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
        children: [
          _buildDeviceHeader(
            colors: colors,
            totalCount: sites.length,
            activeCount: enabledSites.length,
          ),
          ListView.separated(
            itemCount: enabledSites.length,
            shrinkWrap: true,
            padding: 15.vertical,
            physics: NeverScrollableScrollPhysics(),
            separatorBuilder: (context, index) => 10.verticalSpace,
            itemBuilder: (context, index) {
              var site = enabledSites[index];
              return DeviceCardView(
                site: site,
                onEdit: () => _openEditDevice(site),
                onDisable: () {
                  HapticFeedback.mediumImpact();

                  _updateDeviceStatus(site.simNumber, 0);
                },
                onDelete: () => _handleDelete(site),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceHeader({
    required ColorScheme colors,
    required int totalCount,
    required int activeCount,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your Devices',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                  letterSpacing: -0.2,
                ),
              ),
              3.verticalSpace,
              Text(
                '$activeCount active of $totalCount devices',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: colors.primaryContainer.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.devices_rounded,
                size: 16,
                color: colors.onPrimaryContainer,
              ),
              6.horizontalSpace,
              Text(
                '$activeCount',
                style: TextStyle(
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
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
          onTap: _openAddDevice,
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
                  TextConstants.add_device_form_title,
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

  Widget _buildEmptyState({
    required ColorScheme colors,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
  }) {
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 130),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                color: iconColor.commonOpacity(0.07),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    color: iconColor.commonOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: iconColor.commonOpacity(0.10)),
                  ),
                  child: Icon(icon, size: 40, color: iconColor),
                ),
              ),
            ),
            26.verticalSpace,
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
                letterSpacing: -0.3,
              ),
            ),
            10.verticalSpace,
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(ColorScheme colors) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 130),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: colors.error.commonOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_off_rounded,
                size: 42,
                color: colors.error,
              ),
            ),
            22.verticalSpace,
            Text(
              'Something went wrong',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
              ),
            ),
            8.verticalSpace,
            Text(
              'We couldn\'t load your devices. Please try again.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            20.verticalSpace,
            FilledButton.icon(
              onPressed: _loadSites,
              icon: const Icon(Icons.refresh_rounded, size: 19),
              label: const Text('Try Again'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 11,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ],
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
