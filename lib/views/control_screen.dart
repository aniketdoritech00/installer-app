import 'package:di_cqur/db/database_helper.dart';
import 'package:di_cqur/db/db_model/create_site_model.dart';
import 'package:di_cqur/db/db_model/device_status_model.dart';
import 'package:di_cqur/repository/user_repo.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/formate_date_time.dart';
import 'package:di_cqur/utils/ui_extensions.dart';
import 'package:di_cqur/views/auth_gateway.dart';
import 'package:di_cqur/ui/screens/health_details/health_details.dart';
import 'package:di_cqur/views/settings/site_settings_details.dart';
import '../cubits/controls/controls_cubit.dart';
import '../db/db_model/settings_model/zone_status_check.dart';
import '../repository/zone_status_repo.dart';

class ControlScreen extends StatefulWidget {
  final String phoneNo;
  final String deviceName;
  final SiteMasterModel site;

  const ControlScreen({
    super.key,
    required this.phoneNo,
    required this.deviceName,
    required this.site,
  });

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen>
    with TickerProviderStateMixin {
  static const Duration _panicDuration = Duration(seconds: 3);
  static const Duration _resetDuration = Duration(seconds: 3);

  /// Small movement allowed while holding the panic button.
  static const double _panicMovementTolerance = 35.0;
  static const double _resetMovementTolerance = 35.0;

  String _selectedButton = '';

  List<ZoneSetting> zones = [];

  bool _isPanicHolding = false;
  bool _isPanicSending = false;

  bool _isResetHolding = false;
  bool _isResetSending = false;

  Offset? _panicStartPosition;
  Offset? _resetStartPosition;

  Timer? _panicTimer;
  Timer? _resetTimer;

  late final AnimationController _panicController;
  late final AnimationController _resetController;

  late final UserRepository userRepository = UserRepository();
  UserModel? userModel;

  @override
  void initState() {
    super.initState();

    _panicController = AnimationController(
      vsync: this,
      duration: _panicDuration,
    );

    _resetController = AnimationController(
      vsync: this,
      duration: _resetDuration,
    );

    initialLoad();
  }

  Future<void> initialLoad() async {
    context.read<ControlCubit>().loadStatus(phoneNo: widget.phoneNo);
  }

  @override
  void dispose() {
    _panicTimer?.cancel();
    _resetTimer?.cancel();
    _panicController.dispose();
    _resetController.dispose();

    super.dispose();
  }

  void _startPanicHold(Offset position) {
    if (_isPanicHolding || _isPanicSending) {
      return;
    }

    _panicStartPosition = position;

    _panicTimer?.cancel();

    HapticFeedback.mediumImpact();

    setState(() {
      _isPanicHolding = true;
    });

    _panicController
      ..stop()
      ..reset()
      ..forward();

    _panicTimer = Timer(_panicDuration, () {
      if (!mounted) return;

      if (_isPanicHolding && !_isPanicSending) {
        _sendPanicAlert();
      }
    });
  }

  void _handlePanicMove(Offset currentPosition) {
    if (!_isPanicHolding || _panicStartPosition == null || _isPanicSending) {
      return;
    }

    final distance = (currentPosition - _panicStartPosition!).distance;

    /// Ignore small finger movements.
    ///
    /// Only cancel if the finger moves significantly.
    if (distance > _panicMovementTolerance) {
      _cancelPanicHold();
    }
  }

  void _handlePanicRelease() {
    if (!_isPanicHolding || _isPanicSending) {
      return;
    }

    _cancelPanicHold();
  }

  void _cancelPanicHold() {
    if (!_isPanicHolding || _isPanicSending) {
      return;
    }

    _panicTimer?.cancel();
    _panicTimer = null;

    _panicController
      ..stop()
      ..reset();

    _panicStartPosition = null;

    if (!mounted) return;

    setState(() {
      _isPanicHolding = false;
    });

    HapticFeedback.lightImpact();
  }

  Future<void> _sendPanicAlert() async {
    if (!mounted || _isPanicSending) {
      return;
    }

    _panicTimer?.cancel();
    _panicTimer = null;

    _panicStartPosition = null;

    _panicController
      ..stop()
      ..value = 1.0;

    setState(() {
      _isPanicHolding = false;
      _isPanicSending = true;
    });

    HapticFeedback.heavyImpact();

    try {
      final cubit = context.read<ControlCubit>();

      await cubit.panic(widget.phoneNo);

      if (!mounted) return;

      await _showPanicSuccessDialog();

      if (!mounted) return;

      _resetPanicState();
    } catch (e) {
      if (!mounted) return;

      _resetPanicState();

      _showPanicErrorSnackBar();
    }
  }

  void _resetPanicState() {
    _panicTimer?.cancel();
    _panicTimer = null;

    _panicStartPosition = null;

    _panicController
      ..stop()
      ..reset();

    if (!mounted) return;

    setState(() {
      _isPanicHolding = false;
      _isPanicSending = false;
    });
  }

  void _startResetHold(Offset position) {
    if (_isResetHolding || _isResetSending) {
      return;
    }

    _resetStartPosition = position;

    _resetTimer?.cancel();

    HapticFeedback.mediumImpact();

    setState(() {
      _isResetHolding = true;
    });

    _resetController
      ..stop()
      ..reset()
      ..forward();

    _resetTimer = Timer(_resetDuration, () {
      if (!mounted) return;

      if (_isResetHolding && !_isResetSending) {
        _sendResetAlert();
      }
    });
  }

  void _handleResetMove(Offset currentPosition) {
    if (!_isResetHolding || _resetStartPosition == null || _isResetSending) {
      return;
    }

    final distance = (currentPosition - _resetStartPosition!).distance;

    if (distance > _resetMovementTolerance) {
      _cancelResetHold();
    }
  }

  void _handleResetRelease() {
    if (!_isResetHolding || _isResetSending) {
      return;
    }

    _cancelResetHold();
  }

  void _cancelResetHold() {
    if (!_isResetHolding || _isResetSending) {
      return;
    }

    _resetTimer?.cancel();
    _resetTimer = null;

    _resetController
      ..stop()
      ..reset();

    _resetStartPosition = null;

    if (!mounted) return;

    setState(() {
      _isResetHolding = false;
    });

    HapticFeedback.lightImpact();
  }

  Future<void> _sendResetAlert() async {
    if (!mounted || _isResetSending) {
      return;
    }
    _resetTimer?.cancel();
    _resetTimer = null;
    _resetStartPosition = null;
    _resetController
      ..stop()
      ..value = 1.0;
    setState(() {
      _isResetHolding = false;
      _isResetSending = true;
    });

    HapticFeedback.heavyImpact();

    try {
      final cubit = context.read<ControlCubit>();
      await cubit.reset(widget.phoneNo);
      if (!mounted) return;
      _resetResetState();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('System reset successful'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _resetResetState();
      _showErrorSnackBar('Failed to reset system.');
    }
  }

  void _resetResetState() {
    _resetTimer?.cancel();
    _resetTimer = null;
    _resetStartPosition = null;
    _resetController
      ..stop()
      ..reset();
    if (!mounted) return;
    setState(() {
      _isResetHolding = false;
      _isResetSending = false;
    });
  }

  Future<void> _handleAuthenticationSuccess(bool value) async {
    if (!mounted) return;
    Navigator.pop(context);
    HapticFeedback.selectionClick();

    if (value) {
      context.read<ControlCubit>().arm(widget.phoneNo);
    } else {
      context.read<ControlCubit>().disarm(widget.phoneNo);
    }

    safePrint('arm command sent for Value => $value');
  }

  Future<void> _showPanicSuccessDialog() async {
    if (!mounted) return;

    final colors = Theme.of(context).colorScheme;

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: colors.scrim.commonOpacity(0.55),
      builder: (dialogContext) {
        final dialogColors = Theme.of(dialogContext).colorScheme;

        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: dialogColors.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: dialogColors.outlineVariant.commonOpacity(0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: dialogColors.shadow.commonOpacity(0.18),
                  blurRadius: 35,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).commonOpacity(0.10),
                      shape: BoxShape.circle,
                    ),
                    child: Container(
                      margin: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).commonOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Color(0xFF059669),
                        size: 42,
                      ),
                    ),
                  ),

                  20.verticalSpace,
                  Text(
                    'Panic Alert Sent',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: dialogColors.onSurface,
                    ),
                  ),

                  8.verticalSpace,

                  Text(
                    'Your panic alert has been sent successfully.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: dialogColors.onSurfaceVariant,
                    ),
                  ),

                  18.verticalSpace,
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: dialogColors.surfaceContainerHighest.commonOpacity(
                        0.55,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: dialogColors.outlineVariant.commonOpacity(0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: dialogColors.primary.commonOpacity(0.10),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.router_rounded,
                            color: dialogColors.primary,
                            size: 20,
                          ),
                        ),

                        11.horizontalSpace,

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Alert sent from',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: dialogColors.onSurfaceVariant,
                                ),
                              ),
                              2.verticalSpace,
                              Text(
                                widget.deviceName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: dialogColors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).commonOpacity(0.10),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'SENT',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF059669),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  22.verticalSpace,
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: dialogColors.primary,
                        foregroundColor: dialogColors.onPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Done',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPanicErrorSnackBar() {
    if (!mounted) return;

    final colors = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.commonOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),

              10.horizontalSpace,

              const Expanded(
                child: Text(
                  'Failed to send panic alert.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: colors.error,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  Future<void> openZoneSettings() async {
    final result = await showZoneSettingBottomSheet(
      context: context,
      zones: zones,
    );

    if (result == null || !mounted) {
      return;
    }

    final repository = ZoneStatusRepository();

    for (final zone in result) {
      await repository.insertZone(zone);
    }

    if (!mounted) return;

    setState(() {
      zones = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return BlocConsumer<ControlCubit, ControlState>(
      listener: (context, state) {
        if (state.errorMessage == null || state.errorMessage!.trim().isEmpty) {
          return;
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;

          _showErrorSnackBar(state.errorMessage!);
        });
      },
      builder: (context, state) {
        final cubit = context.read<ControlCubit>();
        return CustomScaffold(
          title: 'Control Panel',
          actions: [
            if (AppUtils.isUser)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  tooltip: 'Site Settings',
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.push(
                      context,
                      PageTransition(
                        type: PageTransitionType.rightToLeft,
                        child: SiteSettingsDetails(site: widget.site),
                      ),
                    );
                  },
                  icon: const Icon(Icons.menu_rounded),
                ),
              ),
          ],
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroCard(colors),
                20.verticalSpace,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildPanicButton()),
                    12.horizontalSpace,
                    Expanded(child: _buildResetButton()),
                  ],
                ),
                30.verticalSpace,
                _buildSectionHeader('System Controls', colors),
                _buildSystemControls(context, colors, state, cubit),
                30.verticalSpace,
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSystemControls(
    BuildContext context,
    ColorScheme colors,
    ControlState state,
    ControlCubit cubit,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant.commonOpacity(0.55)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.commonOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            _buildSwitchTile(
              title: 'ARM / DISARM',
              subtitle: state.armingDisarmingFailed
                  ? 'System ${state.isArmed ? 'armed' : 'disarmed'} failed'
                  : state.isArmed
                  ? 'System is Armed'
                  : 'System is Disarmed',
              icon: state.isArmed
                  ? Icons.security_rounded
                  : Icons.gpp_good_outlined,
              iconColor: state.armingDisarmingFailed
                  ? Colors.red
                  : state.isArmed
                  ? Colors.red
                  : Colors.green,
              value: state.isArmed,
              isLoading: state.isArmingDisarming,
              onChanged: (value) {
                if (state.isArmingDisarming) return;
                Navigator.push(
                  context,
                  PageTransition(
                    type: PageTransitionType.rightToLeft,
                    child: AuthGatewayScreen(
                      key: const ValueKey('authentication'),
                      onAuthSuccess: () {
                        _handleAuthenticationSuccess(value);
                      },
                    ),
                  ),
                );
              },
            ),

            if (!AppUtils.isUser) ...[
              context.divider(indent: 56, opacity: 0.45),
              _buildSwitchTile(
                title: 'Hooter Control',
                subtitle: state.isHooterOn ? 'Hooter is ON' : 'Hooter is OFF',
                icon: state.isHooterOn
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                iconColor: state.isHooterOn
                    ? Colors.orange
                    : colors.onSurfaceVariant,
                value: state.isHooterOn,
                onChanged: (value) {
                  HapticFeedback.selectionClick();

                  cubit.hooterOnOff(widget.phoneNo, value);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResetButton() {
    final colors = Theme.of(context).colorScheme;
    final primaryColor = colors.primary;

    return AnimatedBuilder(
      animation: _resetController,
      builder: (context, child) {
        final progress = _resetController.value;

        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            _startResetHold(event.position);
          },
          onPointerMove: (event) {
            _handleResetMove(event.position);
          },
          onPointerUp: (_) {
            _handleResetRelease();
          },
          onPointerCancel: (_) {
            _handleResetRelease();
          },
          child: AnimatedScale(
            scale: _isResetHolding ? 0.97 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: Container(
              height: 148,
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _isResetSending
                      ? Colors.orange.commonOpacity(0.35)
                      : primaryColor.commonOpacity(0.28),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _isResetSending
                        ? Colors.orange.commonOpacity(0.08)
                        : primaryColor.commonOpacity(
                            _isResetHolding ? 0.14 : 0.06,
                          ),
                    blurRadius: _isResetHolding ? 20 : 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    if (_isResetHolding)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: progress,
                          widthFactor: 1,
                          child: Container(
                            color: primaryColor.commonOpacity(0.07),
                          ),
                        ),
                      ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 56,
                            height: 56,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: 56,
                                  height: 56,
                                  child: CircularProgressIndicator(
                                    value: _isResetHolding ? progress : 0,
                                    strokeWidth: 3.5,
                                    backgroundColor: primaryColor.commonOpacity(
                                      0.08,
                                    ),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      primaryColor,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color:
                                        (_isResetSending
                                                ? Colors.orange
                                                : primaryColor)
                                            .commonOpacity(0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _isResetSending
                                        ? Icons.send_rounded
                                        : Icons.restart_alt_rounded,
                                    size: 23,
                                    color: _isResetSending
                                        ? Colors.orange
                                        : primaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          9.verticalSpace,
                          Text(
                            _isResetSending
                                ? 'Resetting...'
                                : _isResetHolding
                                ? 'Hold ${(_resetDuration.inSeconds - progress * _resetDuration.inSeconds).ceil()}s'
                                : 'Reset',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _isResetSending
                                  ? Colors.orange
                                  : colors.onSurface,
                            ),
                          ),
                          3.verticalSpace,
                          Text(
                            _isResetSending
                                ? 'Please wait'
                                : _isResetHolding
                                ? 'Keep holding'
                                : 'Hold for 3 seconds',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPanicButton() {
    final colors = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _panicController,
      builder: (context, child) {
        final progress = _panicController.value;

        return Listener(
          behavior: HitTestBehavior.opaque,

          onPointerDown: (event) {
            _startPanicHold(event.position);
          },

          onPointerMove: (event) {
            _handlePanicMove(event.position);
          },

          onPointerUp: (_) {
            _handlePanicRelease();
          },

          onPointerCancel: (_) {
            _handlePanicRelease();
          },

          child: AnimatedScale(
            scale: _isPanicHolding ? 0.97 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,

            child: Container(
              height: 148,
              width: double.infinity,

              decoration: BoxDecoration(
                color: colors.surface,

                borderRadius: BorderRadius.circular(18),

                border: Border.all(
                  color: _isPanicSending
                      ? Colors.orange.commonOpacity(0.35)
                      : Colors.redAccent.commonOpacity(0.28),
                  width: 1.2,
                ),

                boxShadow: [
                  BoxShadow(
                    color: _isPanicSending
                        ? Colors.orange.commonOpacity(0.08)
                        : Colors.redAccent.commonOpacity(
                            _isPanicHolding ? 0.14 : 0.06,
                          ),
                    blurRadius: _isPanicHolding ? 20 : 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),

              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    if (_isPanicHolding)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: progress,
                          widthFactor: 1,
                          child: Container(
                            color: Colors.redAccent.commonOpacity(0.07),
                          ),
                        ),
                      ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 56,
                            height: 56,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: 56,
                                  height: 56,
                                  child: CircularProgressIndicator(
                                    value: _isPanicHolding ? progress : 0,
                                    strokeWidth: 3.5,
                                    backgroundColor: Colors.redAccent
                                        .commonOpacity(0.08),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                          Colors.redAccent,
                                        ),
                                  ),
                                ),

                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color:
                                        (_isPanicSending
                                                ? Colors.orange
                                                : Colors.redAccent)
                                            .commonOpacity(0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _isPanicSending
                                        ? Icons.send_rounded
                                        : Icons.warning_amber_rounded,
                                    size: 23,
                                    color: _isPanicSending
                                        ? Colors.orange
                                        : Colors.redAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          9.verticalSpace,

                          Text(
                            _isPanicSending
                                ? 'Sending...'
                                : _isPanicHolding
                                ? 'Hold ${(_panicDuration.inSeconds - progress * _panicDuration.inSeconds).ceil()}s'
                                : 'Panic',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _isPanicSending
                                  ? Colors.orange
                                  : colors.onSurface,
                            ),
                          ),

                          3.verticalSpace,

                          Text(
                            _isPanicSending
                                ? 'Please wait'
                                : _isPanicHolding
                                ? 'Keep holding'
                                : 'Hold for 3 seconds',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    final isPressed = _selectedButton == label;

    return GestureDetector(
      onTapDown: (_) {
        if (!mounted) return;

        setState(() {
          _selectedButton = label;
        });
      },

      onTapUp: (_) {
        _clearSelectedButton();
      },

      onTapCancel: () {
        _clearSelectedButton();
      },

      onTap: onTap,

      child: AnimatedScale(
        scale: isPressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          height: 148,
          width: double.infinity,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.commonOpacity(0.22), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: color.commonOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),

          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color.commonOpacity(0.09),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 26, color: color),
                ),
                9.verticalSpace,
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                3.verticalSpace,
                Text(
                  'Tap to reset',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _clearSelectedButton() {
    if (!mounted) return;

    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted) return;

      setState(() {
        _selectedButton = '';
      });
    });
  }

  Widget _buildHeroCard(ColorScheme colors) {
    DeviceStatus deviceStatus =
        context.read<ControlCubit>().deviceStatus ?? DeviceStatus.empty();
    final deviceHealth = getDeviceStatusInfo(deviceStatus);
    final dateTime = formatDateTimeSeparate(deviceStatus.receivedAt);
    final info = getSystemStatusInfo(deviceStatus.systemStatus);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            PageTransition(
              type: PageTransitionType.rightToLeft,
              child: HealthDetails(
                device: deviceStatus,
                noOfZones: widget.site.numberOfZone,
                siteName: widget.site.siteName,
                phoneNo: widget.site.simNumber,
                userId: 0,
              ),
            ),
          );

          // Add navigation here when required.
        },

        child: Container(
          width: double.infinity,

          decoration: BoxDecoration(
            color: colors.surface,

            borderRadius: BorderRadius.circular(18),

            border: Border.all(color: colors.outlineVariant.commonOpacity(0.3)),

            boxShadow: [
              BoxShadow(
                color: colors.shadow.commonOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),

          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 5, color: const Color(0xFF10B981)),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.deviceName,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: colors.onSurface,
                                    letterSpacing: -0.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),

                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: colors.onSurfaceVariant.commonOpacity(
                                    0.05,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: colors.onSurfaceVariant,
                                ),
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

                          14.verticalSpace,

                          context.divider(opacity: 0.35),

                          10.verticalSpace,

                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 13,
                                color: colors.onSurfaceVariant.commonOpacity(
                                  0.7,
                                ),
                              ),

                              6.horizontalSpace,

                              Expanded(
                                child: Text(
                                  deviceStatus.receivedAt == "NA" ||
                                          deviceStatus.receivedAt.isEmpty
                                      ? "No data received"
                                      : "Updated: ${formatDateOnly(dateTime['date'] ?? '')} at ${dateTime['time'] ?? ''}",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: colors.onSurfaceVariant
                                        .commonOpacity(0.8),
                                    letterSpacing: -0.1,
                                  ),
                                  overflow: TextOverflow.ellipsis,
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

  Widget _buildSectionHeader(String title, ColorScheme colors) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: colors.onSurfaceVariant.commonOpacity(0.8),
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool isLoading = false,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading
            ? null
            : () {
                onChanged(!value);
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.commonOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: isLoading
                    ? Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(iconColor),
                        ),
                      )
                    : Icon(icon, color: iconColor, size: 22),
              ),
              16.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                    2.verticalSpace,
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: subtitle.contains('faild')
                            ? Colors.red
                            : colors.onSurfaceVariant,
                        fontWeight: subtitle.contains('faild')
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              if (isLoading)
                const SizedBox(
                  width: 48,
                  height: 24,
                  child: Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else
                Switch.adaptive(
                  value: value,
                  onChanged: onChanged,
                  activeThumbColor: colors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    final colors = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error_outline_rounded, color: colors.onError),

              12.horizontalSpace,

              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: colors.error,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  Future<List<ZoneSetting>?> showZoneSettingBottomSheet({
    required BuildContext context,
    required List<ZoneSetting> zones,
  }) {
    final localZones = zones
        .map(
          (zone) => ZoneSetting(
            index: zone.index,
            name: zone.name,
            enabled: zone.enabled,
            simNumber: widget.phoneNo,
          ),
        )
        .toList();

    return showModalBottomSheet<List<ZoneSetting>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) {
        final colors = Theme.of(context).colorScheme;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: colors.outlineVariant.commonOpacity(0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Zone Settings',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: colors.onSurface,
                              ),
                            ),

                            3.verticalSpace,

                            Text(
                              'Configure your device zones',
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),

                      IconButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),

                  12.verticalSpace,
                  if (localZones.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(
                            Icons.grid_view_rounded,
                            size: 42,
                            color: colors.onSurfaceVariant.commonOpacity(0.5),
                          ),

                          12.verticalSpace,

                          Text(
                            'No zones available',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: colors.onSurface,
                            ),
                          ),

                          4.verticalSpace,

                          Text(
                            'There are no zones configured for this device.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const BouncingScrollPhysics(),
                        itemCount: localZones.length,
                        separatorBuilder: (_, __) =>
                            context.divider(indent: 56, opacity: 0.3),
                        itemBuilder: (context, index) {
                          final zone = localZones[index];

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 3,
                            ),
                            leading: Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: colors.primary.commonOpacity(0.10),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                zone.index.toString(),
                                style: TextStyle(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            title: Text(
                              zone.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: colors.onSurface,
                              ),
                            ),
                            subtitle: Text(
                              zone.enabled ? 'Zone enabled' : 'Zone disabled',
                              style: TextStyle(
                                fontSize: 11,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            trailing: Switch.adaptive(
                              value: zone.enabled,
                              activeThumbColor: colors.primary,
                              onChanged: (value) {
                                setModalState(() {
                                  zone.enabled = value;
                                });
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  18.verticalSpace,
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      12.horizontalSpace,
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(context, localZones);
                          },
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            backgroundColor: colors.primary,
                            foregroundColor: colors.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: const Text(
                            'Save Changes',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

SystemStatusInfo getSystemStatusInfo(String? status) {
  final value = status?.trim().toUpperCase() ?? '';

  debugPrint('Status for view => $value');

  if (value.contains('DISARMED')) {
    return SystemStatusInfo(
      label: 'Disarmed',
      color: Colors.green,
      icon: Icons.lock_open_rounded,
      description: 'System is disarmed',
    );
  }

  if (value.contains('ARMED')) {
    return SystemStatusInfo(
      label: 'Armed',
      color: Colors.red,
      icon: Icons.lock_rounded,
      description: 'System is armed',
    );
  }

  if (value.contains('PANIC')) {
    return SystemStatusInfo(
      label: 'Panic',
      color: Colors.deepOrange,
      icon: Icons.warning_rounded,
      description: 'Emergency triggered',
    );
  }

  if (value.contains('RESET')) {
    return SystemStatusInfo(
      label: 'Reset',
      color: Colors.blue,
      icon: Icons.restart_alt_rounded,
      description: 'System reset recently',
    );
  }

  return SystemStatusInfo(
    label: 'Unknown',
    color: Colors.grey,
    icon: Icons.help_outline_rounded,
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
