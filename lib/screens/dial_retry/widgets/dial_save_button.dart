import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';

class DialSaveButton extends StatelessWidget {
  final bool isSyncing;
  final SyncStatus syncStatus;
  final VoidCallback onPressed;

  const DialSaveButton({
    super.key,
    required this.isSyncing,
    required this.syncStatus,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return CommandGlassButton(
      onPressed: isSyncing
          ? null
          : () {
              HapticFeedback.mediumImpact();
              onPressed();
            },
      color: syncStatus == SyncStatus.updated ? Colors.teal : colors.primary,
      icon: syncStatus == SyncStatus.updated
          ? Icons.check_circle_rounded
          : Icons.send_rounded,
      label: syncStatus == SyncStatus.updated
          ? 'Settings Applied'
          : 'Save & Update Panel',
      loading: isSyncing,
      expanded: true,
    );
  }
}
