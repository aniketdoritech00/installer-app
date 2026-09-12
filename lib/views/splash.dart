import 'package:di_cqur/cubits/alarm/alarm_cubit.dart';
import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/cubits/device_status/device_status_cubit.dart';
import 'package:di_cqur/cubits/panel_user_setting/panel_user_setting_cubit.dart';
import 'package:di_cqur/cubits/permission/permission_cubit.dart';
import 'package:di_cqur/cubits/sim_detail/sim_detail_cubit.dart';
import 'package:di_cqur/cubits/sync_time/sync_time_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/repository/sim_details_repo.dart';
import 'package:di_cqur/service/sim_sms_service.dart';
import 'package:di_cqur/service/sms_listing_service.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/auth_gateway.dart';
import 'package:di_cqur/views/main_screen.dart';
import 'package:di_cqur/ui/screens/permission/permission_screen.dart';
import 'package:di_cqur/widget/site_settings/sim_selection_sheet.dart';
import 'package:google_fonts/google_fonts.dart';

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
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => const PermissionScreen(),
        settings: const RouteSettings(name: '/permission_screen'),
      ),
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
      smsService.startListening(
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
        // Only fire if the status or step actually changes.
        // This prevents redundant navigation calls when only the map updates.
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
        Navigator.of(context).pushReplacement(
          PageTransition(
            type: PageTransitionType.fade,
            duration: const Duration(milliseconds: 800),
            child: MainScreen(
              initialIndex: coldStartAlertPayload != null ? 1 : 0,
            ),
          ),
        );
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
          60.verticalSpace,
          Text(
            'DI-CQUR SYSTEM',
            style: GoogleFonts.montserrat(
              textStyle: TextStyle(
                letterSpacing: 8,
                fontWeight: FontWeight.w900,
                color: colors.onSurface,
              ),
            ),
          ),
          20.verticalSpace,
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
