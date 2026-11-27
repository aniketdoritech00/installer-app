import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';

class SyncButton extends StatelessWidget {
  final SyncStatus status;
  final VoidCallback onPressed;
  final bool iconOnly;

  const SyncButton({
    super.key,
    required this.status,
    required this.onPressed,
    this.iconOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final isSyncing = status == SyncStatus.syncing;
    final isSuccess = status == SyncStatus.updated;
    final isFailed = status == SyncStatus.failed;

    final color = isSuccess
        ? Colors.green.shade600
        : isFailed
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.primary;

    return CommandGlassButton(
      label: iconOnly
          ? null
          : (isSyncing
              ? 'Synchronizing...'
              : isSuccess
                  ? 'Synced'
                  : isFailed
                      ? 'Retry Sync'
                      : 'Sync Current Time'),
      icon: isSyncing
          ? null
          : isSuccess
              ? Icons.check_circle_rounded
              : isFailed
                  ? Icons.refresh_rounded
                  : Icons.sync_rounded,
      loading: isSyncing,
      color: color,
      onPressed: isSyncing ? null : onPressed,
      expanded: !iconOnly,
      size: GlassButtonSize.medium,
      tooltip: 'Sync Time with Panel',
    );
  }
}
