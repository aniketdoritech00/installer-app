import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';

class CommandGlassButton extends StatelessWidget {
  final IconData? icon;
  final String? label;
  final VoidCallback? onPressed;
  final Color? color;
  final GlassButtonSize size;
  final GlassButtonVariant variant;
  final bool expanded;
  final bool loading;
  final String? tooltip;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final BorderRadiusGeometry? borderRadius;
  final List<BoxShadow>? boxShadow;
  final bool disableWhileCommandActive;

  const CommandGlassButton({
    super.key,
    this.icon,
    this.label,
    this.onPressed,
    this.color,
    this.size = GlassButtonSize.medium,
    this.variant = GlassButtonVariant.tinted,
    this.expanded = false,
    this.loading = false,
    this.tooltip,
    this.margin,
    this.padding,
    this.borderRadius,
    this.boxShadow,
    this.disableWhileCommandActive = true,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CommandCubit, CommandState>(
      builder: (context, state) {
        final activeCommand = state.activeCommand;
        final bool isCommandActive =
            activeCommand != null &&
            (activeCommand.status == CommandStatus.waiting ||
                activeCommand.status == CommandStatus.queued);
        final bool isDisabled =
            (disableWhileCommandActive && isCommandActive) ||
            onPressed == null;

        Widget button = GlassButton(
          icon: icon,
          label: label,
          onPressed: isDisabled ? null : onPressed,
          color: color,
          size: size,
          variant: variant,
          expanded: expanded,
          tooltip: tooltip,
          loading: loading,
          padding: padding,
          borderRadius: borderRadius,
          boxShadow: boxShadow,
        );

        if (margin != null) {
          button = Padding(padding: margin!, child: button);
        }

        return button;
      },
    );
  }
}
