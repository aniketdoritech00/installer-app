import 'package:di_cqur/core/services/alert_notification_service.dart';
import 'package:di_cqur/core/services/sim_sms_service.dart';
import 'package:di_cqur/core/services/sms_listing_service.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';
import 'package:di_cqur/screens/auth/cubits/permission_cubit.dart';
import 'package:di_cqur/screens/auth/screens/auth_gateway.dart';
import 'package:di_cqur/screens/auth/screens/permission_screen.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/panel_users/penal_user/cubits/panel_user_setting_cubit.dart';
import 'package:di_cqur/screens/settings/cubits/sim_detail_cubit.dart';
import 'package:di_cqur/screens/settings/repositories/sim_details_repo.dart';
import 'package:di_cqur/screens/settings/widgets/site_settings/sim_selection_sheet.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  bool _isInitialized = false;
  bool _isPermissionScreenOpen = false; // Guard to prevent double navigation
  late final AnimationController _pulseController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PermissionCubit>().startPermissionFlow();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final cubit = context.read<PermissionCubit>();
      cubit.clearWaitingForSettings();
      cubit.refreshPermissionStatuses();
    }
  }

  void _onPermissionStateChanged(BuildContext context, PermissionState state) {
    if (!mounted) return;

    switch (state.status) {
      case PermissionFlowStatus.allGranted:
        _bootApp();
        break;
      case PermissionFlowStatus.rationale:
      case PermissionFlowStatus.permanentlyDenied:
      case PermissionFlowStatus.restrictedSettings:
        _navigateToPermissions();
        break;
      case PermissionFlowStatus.error:
        _handleError(state.errorMessage);
        break;
      default:
        break;
    }
  }

  Future<void> _navigateToPermissions() async {
    // If the permission screen is already visible or we've started booting, don't push another
    if (_isPermissionScreenOpen || _isInitialized || !mounted) return;

    _isPermissionScreenOpen = true;
    final result = await context.pushScreen<bool>(
      const PermissionScreen(),
      settings: const RouteSettings(name: '/permission_screen'),
    );

    _isPermissionScreenOpen = false;

    if (result == true && mounted) {
      _bootApp();
    }
  }

  Future<void> _bootApp() async {
    if (_isInitialized || !mounted) return;
    setState(() => _isInitialized = true);

    try {
      // Start background listener
      final smsService = SmsService();
      await smsService.startListening(
        context.read<SimDetailCubit>(),
        context.read<DeviceStatusCubit>(),
        context.read<ControlCubit>(),
        context.read<PanelUserCubit>(),
        context.read<AlarmCubit>(),
        context.read<ZoneCubit>(),
        context.read<SyncTimeCubit>(),
      );

      // Check SIM configuration
      final sims = await SimDetailRepository().getByUser(1);
      if (sims == null) {
        final simData = await SimSmsService.getSimList();
        if (mounted && simData.isNotEmpty) {
          await openSimSheet(context, simData, isInitial: true);
        }
      }

      if (mounted) {
        setState(() => _isInitialized = true);
      }
    } catch (e) {
      debugPrint('Boot error: $e');
      if (mounted) setState(() => _isInitialized = true);
    }
  }

  void _handleError(String? message) async {
    final retry = await showAppConfirmationDialog(
      context: context,
      title: 'Security Error',
      message: message ?? 'Failed to verify system security.',
      okText: 'Retry',
      showCancelButton: false,
    );
    if (retry == true && mounted) {
      context.read<PermissionCubit>().startPermissionFlow();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PermissionCubit, PermissionState>(
      listenWhen: (previous, current) {
        return previous.status != current.status ||
            previous.step != current.step;
      },
      listener: _onPermissionStateChanged,
      child: Scaffold(
        body: _isInitialized ? _buildAuthGateway() : _buildSplashUI(),
      ),
    );
  }

  Widget _buildAuthGateway() {
    return AuthGatewayScreen(
      isFirstIn: true,
      onAuthSuccess: () {
        isAppAuthenticated = true;
        final isAlarmLaunch = coldStartAlertPayload != null;
        final isHealthLaunch = coldStartStatusPayload != null;
        final isZoneFaultLaunch = coldStartZoneFaultPayload != null;

        final String targetPath = isAlarmLaunch
            ? AppRoutePaths.alarms
            : AppRoutePaths.devices;

        final Map? savedStatusMap = coldStartStatusPayload;
        final Map? savedFaultMap = coldStartZoneFaultPayload;
        coldStartAlertPayload = null;
        coldStartStatusPayload = null;
        coldStartZoneFaultPayload = null;

        if (mounted) {
          context.go(targetPath);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            try {
              final ctx = navigatorKey.currentContext;
              if (ctx != null && ctx.mounted) {
                if (isAlarmLaunch) {
                  ctx.read<AlarmDevicesCubit>().loadSiteSummaries(
                    forceLoading: true,
                  );
                } else if (isHealthLaunch) {
                  final sender = savedStatusMap?['sender']?.toString() ?? '';
                  final siteName =
                      savedStatusMap?['siteName']?.toString() ?? '';
                  AlertNotificationService.pushHealthDetailsForPanel(
                    ctx,
                    sender,
                    siteName,
                  );
                } else if (isZoneFaultLaunch) {
                  AlertNotificationService.navigateToZoneFaultControl(
                    savedFaultMap,
                  );
                }
              }
            } catch (_) {}
          });
        }
      },
    );
  }

  Widget _buildSplashUI() {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ScaleTransition(
            scale: _scaleAnimation,
            child: Image.asset(AppAssets.mainLogo, width: 240),
          ),
          20.verticalSpace,
          Text(
            'DI-CQUR SYSTEM',
            style: GoogleFonts.montserrat(
              textStyle: TextStyle(
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
          ),
          40.verticalSpace,
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation(
                colors.primary.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
