import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/change_passcode/change_passcode_presentation.dart';

class ChangePasscodeActionButton extends StatelessWidget {
  final String simNumber;
  final String panelPin;

  const ChangePasscodeActionButton({
    super.key,
    required this.simNumber,
    required this.panelPin,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChangePasscodeCubit, ChangePasscodeState>(
      builder: (context, state) {
        final theme = Theme.of(context);
        final dark = theme.brightness == Brightness.dark;
        final syncing = state.status == ChangePasscodeStatus.syncing;
        final verifying = state.status == ChangePasscodeStatus.verifying;
        final sending = state.status == ChangePasscodeStatus.sending;
        final updated = state.status == ChangePasscodeStatus.success;
        final failed = state.status == ChangePasscodeStatus.failure;
        final busy = state.isSaving;
        final enabled = !busy && !updated;

        final text = syncing
            ? 'Updating Panel...'
            : verifying
            ? 'Verifying PIN...'
            : sending
            ? 'Sending Command...'
            : updated
            ? 'Passcode Updated'
            : failed
            ? 'Retry Change'
            : 'Change Passcode';

        final icon = updated
            ? Icons.check_circle_rounded
            : failed
            ? Icons.refresh_rounded
            : Icons.lock_reset_rounded;

        final bg = updated
            ? (dark ? Colors.green.shade500 : Colors.green.shade600)
            : failed
            ? theme.colorScheme.error
            : theme.colorScheme.primary;

        return CommandGlassButton(
          label: text,
          onPressed: enabled
              ? () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  context.read<ChangePasscodeCubit>().submitPasscodeChange(
                    simNumber: simNumber,
                    defaultPin: panelPin,
                  );
                }
              : null,
          loading: busy,
          color: bg,
          icon: busy ? null : icon,
          expanded: true,
          size: GlassButtonSize.medium,
        );
      },
    );
  }
}
