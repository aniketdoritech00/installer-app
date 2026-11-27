import 'package:di_cqur/core/services/trusted_clock_service.dart';
import 'package:di_cqur/core/utils/app_exports.dart';

class TimeWarningBanner extends StatelessWidget {
  final TrustedTimeResult? trustedResult;
  final VoidCallback onOpenSettings;

  const TimeWarningBanner({
    super.key,
    required this.trustedResult,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final hasMismatch =
        trustedResult != null &&
        trustedResult!.differenceSeconds >
            TrustedClockService.maxAcceptableDifferenceSeconds;
    final isNotVerified =
        trustedResult == null ||
        trustedResult!.status == ClockVerificationStatus.timeNotVerified;

    if (!hasMismatch && !isNotVerified) return const SizedBox.shrink();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: hasMismatch
            ? colors.error.withValues(alpha: 0.10)
            : colors.tertiary.withValues(alpha: 0.10),
        border: Border.all(
          color: hasMismatch ? colors.error : colors.tertiary,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (hasMismatch ? colors.error : colors.tertiary)
                .withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CommonContainer(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (hasMismatch ? colors.error : colors.tertiary)
                      .withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasMismatch
                      ? Icons.warning_rounded
                      : Icons.info_outline_rounded,
                  color: hasMismatch ? colors.error : colors.tertiary,
                  size: 20,
                ),
              ),
              12.horizontalSpace,
              Expanded(
                child: Text(
                  hasMismatch
                      ? 'Mobile Time Mismatch Detected!'
                      : 'Clock Not Verified',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: hasMismatch ? colors.error : colors.tertiary,
                  ),
                ),
              ),
            ],
          ),
          10.verticalSpace,
          Text(
            hasMismatch
                ? 'Device wall clock differs from trusted time by ${trustedResult?.differenceSeconds ?? 0} seconds (Threshold: ${TrustedClockService.maxAcceptableDifferenceSeconds}s).'
                : 'Trusted time has not been successfully synchronized or a device reboot was detected.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: colors.onSurface.withValues(alpha: 0.85),
            ),
          ),
          14.verticalSpace,
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onOpenSettings,
              icon: const Icon(Icons.settings_rounded, size: 16),
              label: const Text('Open Date & Time Settings'),
              style: ElevatedButton.styleFrom(
                backgroundColor: hasMismatch ? colors.error : colors.tertiary,
                foregroundColor: colors.onError,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
