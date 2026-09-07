import 'package:di_cqur/cubits/alarm/alarm_cubit.dart';
import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/cubits/device_status/device_status_cubit.dart';
import 'package:di_cqur/cubits/panel_user_setting/panel_user_setting_cubit.dart';
import 'package:di_cqur/cubits/permission/permission_cubit.dart';
import 'package:di_cqur/cubits/sim_detail/sim_detail_cubit.dart';
import 'package:di_cqur/cubits/sync_time/sync_time_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/repository/auth_db_service.dart';
import 'package:di_cqur/repository/sim_details_repo.dart';
import 'package:di_cqur/service/sim_sms_service.dart';
import 'package:di_cqur/service/sms_listing_service.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/permission_manager.dart';
import 'package:di_cqur/views/auth_gateway.dart';
import 'package:di_cqur/views/main_screen.dart';
import 'package:di_cqur/widget/site_settings/sim_selection_sheet.dart';
import 'package:permission_handler/permission_handler.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  bool _isDataLoaded = false;
  bool _isNavigating = false;
  bool _isDialogShowing = false;
  bool _hasLeftApp = false;

  late final SmsService _smsService;

  late final AnimationController _pulseController;

  late final Animation<double> _logoScaleAnimation;

  @override
  void initState() {
    super.initState();

    _initialize();
  }

  void _initialize() {
    _smsService = SmsService();

    WidgetsBinding.instance.addObserver(this);

    _initializeAnimation();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      _startPermissionFlow();
    });
  }

  void _initializeAnimation() {
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _logoScaleAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _pulseController.dispose();

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || _isDataLoaded) {
      return;
    }

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _hasLeftApp = true;
      return;
    }

    if (state == AppLifecycleState.resumed && _hasLeftApp) {
      _hasLeftApp = false;
      _handleAppResume();
    }
  }

  Future<void> _handleAppResume() async {
    if (!mounted) {
      return;
    }

    await context.read<PermissionCubit>().handleAppResumed();
  }

  void _startPermissionFlow() {
    if (!mounted) {
      return;
    }

    context.read<PermissionCubit>().startPermissionFlow();
  }

  void _onPermissionStateChanged(BuildContext context, PermissionState state) {
    if (!mounted) {
      return;
    }

    switch (state.status) {
      case PermissionFlowStatus.initial:
        return;

      case PermissionFlowStatus.checking:
        return;

      case PermissionFlowStatus.requesting:
        return;

      case PermissionFlowStatus.waitingForSettings:
        return;

      case PermissionFlowStatus.rationale:
        _showPermissionRationale(state);
        return;

      case PermissionFlowStatus.permanentlyDenied:
        _showPermanentDeniedDialog(state);
        return;

      case PermissionFlowStatus.restrictedSettings:
        _showRestrictedSettingsDialog();
        return;

      case PermissionFlowStatus.allGranted:
        _loadAppData();
        return;

      case PermissionFlowStatus.error:
        _showPermissionError(state);
        return;
    }
  }

  PermissionUIContent? _getPermissionContent(PermissionState state) {
    switch (state.step) {
      case PermissionStep.sms:
      case PermissionStep.phone:
      case PermissionStep.notification:
      case PermissionStep.storage:
        final permission = state.currentPermission;

        if (permission == null) {
          return null;
        }

        return PermissionManager.getDetails(permission);

      case PermissionStep.battery:
        return PermissionManager.getDetails(
          Permission.ignoreBatteryOptimizations,
        );

      case PermissionStep.fullScreenIntent:
        return PermissionManager.getFullScreenDetails();

      case PermissionStep.completed:
        return null;
    }
  }

  Future<void> _showPermissionRationale(PermissionState state) async {
    if (!mounted || _isDialogShowing) {
      return;
    }

    final content = _getPermissionContent(state);

    if (content == null) {
      return;
    }

    await _showCustomPopup(
      content: content,
      onConfirm: () async {
        if (!mounted) {
          return;
        }

        await context.read<PermissionCubit>().requestCurrentPermission();
      },
    );
  }

  Future<void> _showPermanentDeniedDialog(PermissionState state) async {
    if (!mounted || _isDialogShowing) {
      return;
    }

    final permission = state.currentPermission;

    final content = permission != null
        ? PermissionManager.getDetails(permission)
        : PermissionManager.getOverlayDetails();

    await _showCustomPopup(
      content: content,
      isBlocked: true,
      onConfirm: () async {
        if (!mounted) {
          return;
        }

        await context.read<PermissionCubit>().openAppSettings();
      },
    );
  }

  Future<void> _showRestrictedSettingsDialog() async {
    if (!mounted || _isDialogShowing) {
      return;
    }

    final content = PermissionManager.getRestrictedDetails();

    await _showCustomPopup(
      content: content,
      onConfirm: () async {
        if (!mounted) {
          return;
        }

        await context.read<PermissionCubit>().openRestrictedSettings();
      },
    );
  }

  Future<void> _showCustomPopup({
    required PermissionUIContent content,
    required Future<void> Function() onConfirm,
    bool isBlocked = false,
  }) async {
    if (!mounted || _isDialogShowing) {
      return;
    }

    _isDialogShowing = true;

    try {
      final confirmed = await showAppConfirmationDialog(
        context: context,
        title: '${content.title} Required',
        message: isBlocked ? content.denied : content.rationale,
        okText: isBlocked ? 'Open Settings' : content.actionText,
        showCancelButton: false,
        barrierDismissible: false,
        messageAlign: TextAlign.start,
        icon: content.icon,
        primaryColor: isBlocked ? Colors.red : content.color,
      );

      if (!mounted) {
        _isDialogShowing = false;
        return;
      }

      if (confirmed == true) {
        // NOTE: _isDialogShowing is intentionally kept true through this
        // gap. Resetting it before onConfirm() completed a previous popup
        // (releasing the dialog "lock" too early), letting a second dialog
        // slip in while we were still mid-transition to Settings.
        await Future.delayed(const Duration(milliseconds: 150));

        if (!mounted) {
          _isDialogShowing = false;
          return;
        }

        await onConfirm();

        _isDialogShowing = false;

        return;
      }

      _isDialogShowing = false;
    } catch (e) {
      _isDialogShowing = false;

      debugPrint('[SplashScreen] Popup error: $e');
    }
  }

  Future<void> _showPermissionError(PermissionState state) async {
    if (!mounted || _isDialogShowing) {
      return;
    }

    _isDialogShowing = true;

    try {
      await showAppConfirmationDialog(
        context: context,
        title: 'Permission Error',
        message: state.errorMessage ?? 'Unable to verify required permissions.',
        okText: 'Retry',
        showCancelButton: false,
        barrierDismissible: false,
        messageAlign: TextAlign.start,
        icon: Icons.error_outline_rounded,
        primaryColor: Colors.red,
      );

      if (!mounted) {
        return;
      }

      _isDialogShowing = false;

      await context.read<PermissionCubit>().startPermissionFlow();
    } catch (e) {
      _isDialogShowing = false;
    }
  }

  Future<void> _loadAppData() async {
    if (_isDataLoaded || !mounted) {
      return;
    }

    try {
      await Future.wait([_loadStoredPasscode(), _startSmsListener()]);

      if (!mounted) {
        return;
      }

      await _loadSimData();

      if (!mounted) {
        return;
      }

      setState(() {
        _isDataLoaded = true;
      });
    } catch (e, stackTrace) {
      debugPrint('[SplashScreen] Data loading error: $e');

      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _loadStoredPasscode() async {
    try {
      await AuthDbService.getStoredPasscode();
    } catch (e) {
      debugPrint('[SplashScreen] Passcode error: $e');
    }
  }

  Future<void> _startSmsListener() async {
    if (!mounted) {
      return;
    }

    final simCubit = context.read<SimDetailCubit>();

    final deviceCubit = context.read<DeviceStatusCubit>();

    final controlCubit = context.read<ControlCubit>();

    final panelUserCubit = context.read<PanelUserCubit>();

    final alarmCubit = context.read<AlarmCubit>();

    final zoneCubit = context.read<ZoneCubit>();

    final syncTimeCubit = context.read<SyncTimeCubit>();

    try {
      _smsService.startListening(
        simCubit,
        deviceCubit,
        controlCubit,
        panelUserCubit,
        alarmCubit,
        zoneCubit,
        syncTimeCubit,
      );
    } catch (e) {
      debugPrint('[SplashScreen] SMS listener error: $e');
    }
  }

  Future<void> _loadSimData() async {
    if (!mounted) {
      return;
    }

    try {
      final repository = SimDetailRepository();

      final sims = await repository.getByUser(1);

      if (sims != null) {
        return;
      }

      final simData = await SimSmsService.getSimList();

      if (!mounted || simData.isEmpty) {
        return;
      }

      await openSimSheet(context, simData, isInitial: true);
    } catch (e) {
      debugPrint('[SplashScreen] SIM error: $e');
    }
  }

  void _navigateToMainScreen() {
    if (!mounted || _isNavigating) {
      return;
    }

    _isNavigating = true;

    Navigator.of(context).pushReplacement(
      PageTransition(
        type: PageTransitionType.fade,
        duration: const Duration(milliseconds: 1500),
        child: MainScreen(initialIndex: coldStartAlertPayload != null ? 1 : 0),
      ),
    );
  }

  void _handleAuthSuccess() {
    if (!mounted || _isNavigating) {
      return;
    }

    _navigateToMainScreen();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          SystemNavigator.pop();
        }
      },
      child: BlocConsumer<PermissionCubit, PermissionState>(
        listenWhen: (previous, current) {
          return previous.status != current.status ||
              previous.step != current.step;
        },
        listener: _onPermissionStateChanged,
        builder: _buildContent,
      ),
    );
  }

  Widget _buildContent(BuildContext context, PermissionState state) {
    if (_isDataLoaded) {
      return _buildAuthScreen();
    }

    return _buildStaticSplash(context, state);
  }

  Widget _buildAuthScreen() {
    return AuthGatewayScreen(
      key: const ValueKey('auth_screen'),
      isFirstIn: true,
      onAuthSuccess: _handleAuthSuccess,
    );
  }

  Widget _buildStaticSplash(BuildContext context, PermissionState state) {
    final theme = Theme.of(context);

    final colors = theme.colorScheme;

    return Material(
      color: colors.surface,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLogo(),
              const SizedBox(height: 60),
              _buildSystemTitle(context),
              const SizedBox(height: 12),
              _buildLoadingText(context, _getLoadingText(state)),
              const SizedBox(height: 60),
              _buildLoader(colors),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return ScaleTransition(
      scale: _logoScaleAnimation,
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(20),
        child: Image.asset('assets/logo/DI-CQUR-LOGO.png', fit: BoxFit.contain),
      ),
    );
  }

  Widget _buildSystemTitle(BuildContext context) {
    return Text(
      'DI-CQUR SYSTEM',
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        letterSpacing: 6.0,
        fontWeight: FontWeight.w900,
      ),
    );
  }

  Widget _buildLoadingText(BuildContext context, String text) {
    final colors = Theme.of(context).colorScheme;

    return Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: colors.onSurfaceVariant.commonOpacity(0.5),
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildLoader(ColorScheme colors) {
    return SizedBox(
      width: 24,
      height: 24,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(
          colors.primary.commonOpacity(0.5),
        ),
      ),
    );
  }

  String _getLoadingText(PermissionState state) {
    switch (state.status) {
      case PermissionFlowStatus.initial:
        return 'Initializing secure system...';

      case PermissionFlowStatus.checking:
        return _getCheckingText(state);

      case PermissionFlowStatus.requesting:
        return _getRequestingText(state);

      case PermissionFlowStatus.rationale:
        return _getRationaleText(state);

      case PermissionFlowStatus.permanentlyDenied:
        return 'Permission action required...';

      case PermissionFlowStatus.restrictedSettings:
        return 'Restricted settings required...';

      case PermissionFlowStatus.waitingForSettings:
        return 'Waiting for settings...';

      case PermissionFlowStatus.allGranted:
        return 'Security permissions verified...';

      case PermissionFlowStatus.error:
        return 'Permission verification failed...';
    }
  }

  String _getCheckingText(PermissionState state) {
    switch (state.step) {
      case PermissionStep.sms:
        return 'Verifying SMS permission...';

      case PermissionStep.phone:
        return 'Verifying phone permission...';

      case PermissionStep.notification:
        return 'Verifying notification permission...';

      case PermissionStep.storage:
        return 'Verifying storage access...';

      case PermissionStep.battery:
        return 'Verifying battery protection...';

      case PermissionStep.fullScreenIntent:
        return 'Verifying lock screen alerts...';

      case PermissionStep.completed:
        return 'Finalizing security configuration...';
    }
  }

  String _getRequestingText(PermissionState state) {
    switch (state.step) {
      case PermissionStep.sms:
        return 'Requesting SMS permission...';

      case PermissionStep.phone:
        return 'Requesting phone permission...';

      case PermissionStep.notification:
        return 'Requesting notification permission...';

      case PermissionStep.storage:
        return 'Requesting storage access...';

      case PermissionStep.battery:
        return 'Configuring battery protection...';

      case PermissionStep.fullScreenIntent:
        return 'Configuring lock screen alerts...';

      case PermissionStep.completed:
        return 'Finalizing security configuration...';
    }
  }

  String _getRationaleText(PermissionState state) {
    switch (state.step) {
      case PermissionStep.sms:
        return 'SMS permission is required...';

      case PermissionStep.phone:
        return 'Phone permission is required...';

      case PermissionStep.notification:
        return 'Notification permission is required...';

      case PermissionStep.storage:
        return 'Storage access is required...';

      case PermissionStep.battery:
        return 'Battery protection is required...';

      case PermissionStep.fullScreenIntent:
        return 'Lock screen alert permission is required...';

      case PermissionStep.completed:
        return 'Security configuration complete...';
    }
  }
}
