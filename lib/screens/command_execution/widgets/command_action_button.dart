import 'package:di_cqur/core/constants/app_constants.dart';
import 'package:di_cqur/core/widgets/glass_app_button.dart';
import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CommandActionButton extends StatelessWidget {
  final int panelId;
  final String rawCommand;
  final CommandKey commandKey;
  final String label;
  final IconData icon;
  final Color? color;
  final VoidCallback? onSuccess;

  const CommandActionButton({
    super.key,
    required this.panelId,
    required this.rawCommand,
    required this.commandKey,
    required this.label,
    required this.icon,
    this.color,
    this.onSuccess,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = color ?? theme.colorScheme.primary;

    return BlocConsumer<CommandCubit, CommandState>(
      listener: (context, state) {
        if (state.activeCommand?.status == CommandStatus.success) {
          onSuccess?.call();
        }
      },
      builder: (context, state) {
        final PendingCommand? cmd = state.activeCommand;
        final bool isExecuting =
            state.isLoading || (cmd != null && cmd.status.isActive);

        String buttonText = label;
        IconData buttonIcon = icon;
        Color buttonColor = primaryColor;
        int remainingSec = AppConstants.responseTimeoutSeconds;

        if (cmd != null) {
          switch (cmd.status) {
            case CommandStatus.queued:
              buttonText = 'Queued...';
              buttonColor = Colors.orange;
              break;
            case CommandStatus.waiting:
              if (cmd.deadlineAt != null) {
                final diff = cmd.deadlineAt! - DateTime.now().millisecondsSinceEpoch;
                remainingSec = (diff ~/ 1000).clamp(0, AppConstants.responseTimeoutSeconds);
              }
              buttonText = 'Attempt ${cmd.attempt}/${cmd.maxAttempts} (${remainingSec}s)';
              buttonColor = Colors.blue;
              break;
            case CommandStatus.success:
              buttonText = 'Success';
              buttonIcon = Icons.check_circle_rounded;
              buttonColor = Colors.green;
              break;
            case CommandStatus.failed:
              buttonText = 'Failed - Tap to Retry';
              buttonIcon = Icons.refresh_rounded;
              buttonColor = Colors.redAccent;
              break;
            default:
              break;
          }
        }

        return GlassButton(
          onPressed: isExecuting && cmd?.status != CommandStatus.failed
              ? null
              : () {
                  context.read<CommandCubit>().sendCommand(
                        panelId: panelId,
                        rawCommand: rawCommand,
                        commandKey: commandKey,
                      );
                },
          color: buttonColor,
          icon: buttonIcon,
          label: buttonText,
          loading: isExecuting,
          size: GlassButtonSize.medium,
          variant: GlassButtonVariant.filled,
          expanded: true,
        );
      },
    );
  }
}
