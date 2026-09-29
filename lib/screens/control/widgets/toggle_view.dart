import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/ui_extensions.dart';
import 'package:di_cqur/screens/auth/screens/auth_gateway.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';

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
  @override
  Widget build(BuildContext context) {
    return _buildContainer();
  }

  Widget _buildContainer() {
    return Container(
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
            _buildArmDisarm(),
            if (!AppUtils.isUser) ...[
              context.divider(indent: 56, opacity: 0.45),
              _buildHooter(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildArmDisarm() {
    final failed = widget.state.armingDisarmingFailed;
    final armed = widget.state.isArmed;

    return _buildToggle(
      title: 'ARM / DISARM',
      subtitle: failed
          ? 'System ${armed ? 'armed' : 'disarmed'} failed'
          : armed
          ? 'System is Armed'
          : 'System is Disarmed',
      icon: armed ? Icons.security_rounded : Icons.gpp_good_outlined,
      iconColor: failed
          ? widget.colors.error
          : armed
          ? widget.colors.primary
          : widget.colors.error,
      value: armed,
      isLoading: widget.state.isArmingDisarming,
      isFailed: failed,
      onChanged: (value) {
        if (widget.state.isArmingDisarming) return;

        Navigator.push(
          context,
          PageTransition(
            type: PageTransitionType.rightToLeft,
            child: AuthGatewayScreen(
              key: const ValueKey('authentication'),
              onAuthSuccess: () {
                widget.onArmDisarm(value);
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildHooter() {
    final isOn = widget.state.isHooterOn;

    return _buildToggle(
      title: 'Hooter Control',
      subtitle: isOn ? 'Hooter is ON' : 'Hooter is OFF',
      icon: isOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
      iconColor: isOn ? Colors.orange : widget.colors.onSurfaceVariant,
      value: isOn,
      onChanged: (value) {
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
    bool isFailed = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading ? null : () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              _buildIcon(icon: icon, color: iconColor, isLoading: isLoading),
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
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon({
    required IconData icon,
    required Color color,
    required bool isLoading,
  }) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.commonOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: isLoading
          ? Padding(
              padding: const EdgeInsets.all(10),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            )
          : Icon(icon, color: color, size: 22),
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
    required ValueChanged<bool> onChanged,
  }) {
    if (isLoading) {
      return const SizedBox(
        width: 48,
        height: 24,
        child: Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return Switch.adaptive(
      value: value,
      onChanged: onChanged,
      activeTrackColor: widget.colors.primaryContainer,
      activeThumbColor: widget.colors.primary,
    );
  }
}
