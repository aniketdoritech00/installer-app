import 'package:di_cqur/core/helper/biometric_helper.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/auth/repositories/auth_db_service.dart';

Future<void> showBiometricSettings({
  required BuildContext context,
  required bool isBiometricEnabled,
  required ValueChanged<bool> onBiometricChanged,
}) async {
  final status = await checkBiometricStatus();

  if (!context.mounted) return;

  final theme = Theme.of(context);
  final colors = theme.colorScheme;

  bool biometricEnabled = isBiometricEnabled;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useRootNavigator: true,
    builder: (modalContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 6,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                12.verticalSpace,
                Container(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.commonOpacity(0.2),
                        blurRadius: 20,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 12, 28, 28),
                    child: Column(
                      children: [
                        20.verticalSpace,
                        TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 600),
                          tween: Tween(begin: 0, end: 1),
                          curve: Curves.elasticOut,
                          builder: (context, value, child) {
                            return Transform.scale(
                              scale: value,
                              child: Container(
                                width: 86,
                                height: 86,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      colors.primary,
                                      colors.primary.commonOpacity(0.7),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: colors.primary.commonOpacity(0.3),
                                      blurRadius: 15,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.fingerprint_rounded,
                                  size: 44,
                                  color: Colors.white,
                                ),
                              ),
                            );
                          },
                        ),

                        24.verticalSpace,

                        Text(
                          'Secure Access',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),

                        10.verticalSpace,

                        Text(
                          'Use biometric authentication to verify your identity for sensitive operations.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant.commonOpacity(0.8),
                            height: 1.5,
                          ),
                        ),

                        32.verticalSpace,

                        AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: biometricEnabled
                                ? colors.primary.commonOpacity(0.06)
                                : colors.surfaceContainerHighest.commonOpacity(
                                    0.3,
                                  ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: biometricEnabled
                                  ? colors.primary.commonOpacity(0.3)
                                  : colors.outlineVariant.commonOpacity(0.4),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: biometricEnabled
                                      ? colors.primary.commonOpacity(0.12)
                                      : colors.onSurfaceVariant.commonOpacity(
                                          0.1,
                                        ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  biometricEnabled
                                      ? Icons.verified_user_rounded
                                      : Icons.security_rounded,
                                  color: biometricEnabled
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                  size: 24,
                                ),
                              ),

                              16.horizontalSpace,

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Biometric Login',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    Text(
                                      biometricEnabled
                                          ? 'Enhanced security active'
                                          : 'Currently disabled',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: biometricEnabled
                                                ? colors.primary
                                                : colors.onSurfaceVariant,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                              ),

                              Switch.adaptive(
                                value: biometricEnabled,
                                activeThumbColor: colors.primary,
                                onChanged: (value) async {
                                  if (status == BiometricStatus.noHardware) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Biometric hardware not available',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  if (status == BiometricStatus.notEnrolled) {
                                    context.showError(
                                      'No biometrics enrolled on this device',
                                    );

                                    return;
                                  }

                                  HapticFeedback.mediumImpact();

                                  await AuthDbService.updateBiometric(value);

                                  setModalState(() {
                                    biometricEnabled = value;
                                  });

                                  onBiometricChanged(value);
                                },
                              ),
                            ],
                          ),
                        ),

                        32.verticalSpace,

                        AppButton(
                          text: 'Done',
                          onPressed: () {
                            Navigator.of(modalContext).pop();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
