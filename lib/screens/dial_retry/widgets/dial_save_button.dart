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

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: isSyncing
            ? null
            : () {
                HapticFeedback.mediumImpact();
                onPressed();
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: syncStatus == SyncStatus.updated
              ? Colors.teal
              : colors.primary,
          foregroundColor: Colors.white,
          elevation: 3,
          shadowColor: colors.primary.commonOpacity(0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: isSyncing
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  ),
                  12.horizontalSpace,
                  const Text(
                    "Sending to Panel...",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    syncStatus == SyncStatus.updated
                        ? Icons.check_circle_rounded
                        : Icons.send_rounded,
                    size: 20,
                  ),
                  10.horizontalSpace,
                  Text(
                    syncStatus == SyncStatus.updated
                        ? 'Settings Applied'
                        : 'Save & Update Panel',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
