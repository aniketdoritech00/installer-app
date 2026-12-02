import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/ui_extensions.dart';
import 'package:di_cqur/screens/auth/screens/auth_gateway.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/control/widgets/hold_action_button.dart';

class ToggleView extends StatefulWidget {
  final ColorScheme colors;
  final ControlState state;
  final ControlCubit cubit;
  final String phoneNo;
  final ValueChanged<bool> onArmDisarm;

  const ToggleView({
    super.key,
    required this.colors,
    required this.state,
    required this.cubit,
    required this.phoneNo,
    required this.onArmDisarm,
  });

  @override
  State<ToggleView> createState() => _ToggleViewState();
}

class _ToggleViewState extends State<ToggleView> {
  Timer? _countdownTimer;
  int _remainingArmSeconds = 0;
  int _remainingHooterSeconds = 0;

  @override
  void initState() {
    super.initState();
    _startCountdownCheck();
  }

  @override
  void didUpdateWidget(covariant ToggleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.isArmingDisarming || widget.state.isSilentLoading) {
      if (_countdownTimer == null || !_countdownTimer!.isActive) {
        _startCountdownCheck();
      }
    } else {
      _countdownTimer?.cancel();
      _countdownTimer = null;
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdownCheck() {
    _countdownTimer?.cancel();
    _updateRemainingSeconds();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        _updateRemainingSeconds();
      }
    });
  }

  Future<void> _updateRemainingSeconds() async {
    final normalized = AppPreferences.normalizePhone(widget.phoneNo);
    final totalTimeout = AppConstants.getTotalTimeoutSeconds();

    if (widget.state.isArmingDisarming) {
      final int startTime = await AppPreferences.get(
        '${PreferenceKeys.armDisarmStartTime}_$normalized',
        0,
      );
      if (startTime > 0) {
        final elapsed =
            (DateTime.now().millisecondsSinceEpoch - startTime) ~/ 1000;
        final rem = totalTimeout - elapsed;
        if (mounted) {
          setState(() {
            _remainingArmSeconds = rem.clamp(0, totalTimeout);
          });
        }
      } else {
        if (mounted) setState(() => _remainingArmSeconds = totalTimeout);
      }
    } else {
      if (mounted && _remainingArmSeconds != 0) {
        setState(() => _remainingArmSeconds = 0);
      }
    }

    if (widget.state.isSilentLoading) {
      final int startTime = await AppPreferences.get(
        '${PreferenceKeys.silentModeStartTime}_$normalized',
        0,
      );
      if (startTime > 0) {
        final elapsed =
            (DateTime.now().millisecondsSinceEpoch - startTime) ~/ 1000;
        final rem = totalTimeout - elapsed;
        if (mounted) {
          setState(() {
            _remainingHooterSeconds = rem.clamp(0, totalTimeout);
          });
        }
      } else {
        if (mounted) setState(() => _remainingHooterSeconds = totalTimeout);
      }
    } else {
      if (mounted && _remainingHooterSeconds != 0) {
        setState(() => _remainingHooterSeconds = 0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildContainer();
  }

  Widget _buildContainer() {
    return BlocBuilder<CommandCubit, CommandState>(
      builder: (context, commandState) {
        final activeCommand = commandState.activeCommand;
        final bool isCommandActive =
            commandState.isLoading ||
            (activeCommand != null &&
                (activeCommand.status == CommandStatus.waiting ||
                    activeCommand.status == CommandStatus.queued));

        return ValueListenableBuilder<Object?>(
          valueListenable: HoldActionButton.activeButtonNotifier,
          builder: (context, activeAction, child) {
            final bool isHoldActive = activeAction != null;
            final bool isBusy = isCommandActive || isHoldActive;

            return CommonContainer(
              decoration: BoxDecoration(
                color: widget.colors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: widget.colors.outlineVariant.commonOpacity(0.55),
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.colors.shadow.commonOpacity(0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Column(
                  children: [
                    _buildArmDisarm(isBusy),
                    if (!AppUtils.isUser) ...[
                      context.divider(indent: 56, opacity: 0.45),
                      _buildHooter(isBusy),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildArmDisarm(bool isCommandActive) {
    final failed = widget.state.armingDisarmingFailed;
    final armed = widget.state.isArmed;
    final isLoading = widget.state.isArmingDisarming;
    final isDisabled = isLoading || isCommandActive;

    final hasKnownStatus = widget.state.status.toUpperCase() != 'UNKNOWN';
    final subtitleText = !hasKnownStatus
        ? 'System status Unknown'
        : armed
        ? 'System is Armed'
        : 'System is Disarmed';

    return _buildToggle(
      title: 'ARM / DISARM',
      subtitle: subtitleText,
      icon: armed ? Icons.security_rounded : Icons.gpp_good_outlined,
      iconColor: armed ? widget.colors.primary : widget.colors.error,
      value: armed,
      isLoading: isLoading,
      isDisabled: isDisabled,
      remainingSeconds: _remainingArmSeconds,
      isFailed: failed,
      onChanged: (value) {
        if (isDisabled) return;

        context.pushScreen(
          AuthGatewayScreen(
            key: const ValueKey('authentication'),
            onAuthSuccess: () {
              widget.onArmDisarm(value);
            },
          ),
        );
      },
    );
  }

  Widget _buildHooter(bool isCommandActive) {
    final isOn = widget.state.isHooterOn;
    final isLoading = widget.state.isSilentLoading;
    final isDisabled = isLoading || isCommandActive;

    String subtitleText = isOn ? 'Hooter is ON' : 'Hooter is OFF';

    return _buildToggle(
      title: 'Hooter Control',
      subtitle: subtitleText,
      icon: isOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
      iconColor: isOn ? Colors.orange : widget.colors.onSurfaceVariant,
      value: isOn,
      isLoading: isLoading,
      isDisabled: isDisabled,
      remainingSeconds: _remainingHooterSeconds,
      onChanged: (value) {
        if (isDisabled) return;
        HapticFeedback.selectionClick();
        widget.cubit.hooterOnOff(widget.phoneNo, value);
      },
    );
  }

  Widget _buildToggle({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool isLoading = false,
    bool isDisabled = false,
    int remainingSeconds = 0,
    bool isFailed = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isDisabled ? null : () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Opacity(
            opacity: isDisabled && !isLoading ? 0.6 : 1.0,
            child: Row(
              children: [
                _buildIcon(
                  icon: icon,
                  color: iconColor,
                  isLoading: isLoading,
                  remainingSeconds: remainingSeconds,
                ),
                16.horizontalSpace,
                Expanded(
                  child: _buildContent(
                    title: title,
                    subtitle: subtitle,
                    isFailed: isFailed,
                  ),
                ),
                8.horizontalSpace,
                _buildSwitch(
                  value: value,
                  isLoading: isLoading,
                  isDisabled: isDisabled,
                  remainingSeconds: remainingSeconds,
                  onChanged: onChanged,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIcon({
    required IconData icon,
    required Color color,
    required bool isLoading,
    int remainingSeconds = 0,
  }) {
    return CommonContainer(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.commonOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  Widget _buildContent({
    required String title,
    required String subtitle,
    required bool isFailed,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: widget.colors.onSurface,
          ),
        ),
        2.verticalSpace,
        Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            color: isFailed
                ? widget.colors.error
                : widget.colors.onSurfaceVariant,
            fontWeight: isFailed ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildSwitch({
    required bool value,
    required bool isLoading,
    required bool isDisabled,
    required ValueChanged<bool> onChanged,
    int remainingSeconds = 0,
  }) {
    return AppToggleSwitch(
      value: value,
      isDisabled: isDisabled || isLoading,
      onChanged: onChanged,
    );
  }
}
