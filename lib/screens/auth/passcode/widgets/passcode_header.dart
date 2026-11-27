import 'package:di_cqur/core/utils/app_exports.dart';

class PasscodeHeader extends StatelessWidget {
  final AnimationController shakeController;
  final bool showError;
  final bool isLocked;
  final bool isSmallScreen;
  final String errorMessage;

  const PasscodeHeader({
    super.key,
    required this.shakeController,
    required this.showError,
    required this.isLocked,
    required this.isSmallScreen,
    required this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final iconSize = isSmallScreen ? 68.0 : 84.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: shakeController,
          builder: (context, child) {
            final shake = showError
                ? TweenSequence<double>([
                    TweenSequenceItem(
                      tween: Tween(begin: 0, end: -12),
                      weight: 1,
                    ),
                    TweenSequenceItem(
                      tween: Tween(begin: -12, end: 12),
                      weight: 2,
                    ),
                    TweenSequenceItem(
                      tween: Tween(begin: 12, end: -8),
                      weight: 2,
                    ),
                    TweenSequenceItem(
                      tween: Tween(begin: -8, end: 6),
                      weight: 2,
                    ),
                    TweenSequenceItem(
                      tween: Tween(begin: 6, end: 0),
                      weight: 1,
                    ),
                  ]).animate(shakeController).value
                : 0.0;

            return Transform.translate(offset: Offset(shake, 0), child: child);
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer Ambient Glow Ring
              CommonContainer(
                width: iconSize + 24,
                height: iconSize + 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (showError ? colors.error : colors.primary).withValues(
                    alpha: 0.08,
                  ),
                ),
              ),
              // Main Icon Container
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: iconSize,
                height: iconSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: showError
                        ? [
                            colors.errorContainer.withValues(alpha: 0.8),
                            colors.errorContainer.withValues(alpha: 0.4),
                          ]
                        : [
                            colors.primaryContainer.withValues(alpha: 0.8),
                            colors.primaryContainer.withValues(alpha: 0.3),
                          ],
                  ),
                  border: Border.all(
                    color: (showError ? colors.error : colors.primary)
                        .withValues(alpha: 0.35),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (showError ? colors.error : colors.primary)
                          .withValues(alpha: 0.20),
                      blurRadius: 24,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  showError
                      ? Icons.lock_reset_rounded
                      : isLocked
                      ? Icons.lock_outline_rounded
                      : Icons.security_rounded,
                  size: isSmallScreen ? 36 : 42,
                  color: showError ? colors.error : colors.primary,
                ),
              ),
            ],
          ),
        ),
        (isSmallScreen ? 18 : 24).verticalSpace,
        Text(
          isLocked ? 'Security Lockout' : 'Security Passcode',
          textAlign: TextAlign.center,
          style:
              (isSmallScreen
                      ? theme.textTheme.titleLarge
                      : theme.textTheme.headlineSmall)
                  ?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                    letterSpacing: -0.5,
                  ),
        ),
        8.verticalSpace,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Text(
            isLocked
                ? 'Too many incorrect attempts. Please wait or try again later.'
                : 'Enter your 4-digit security PIN to authorize access',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant.withValues(alpha: 0.85),
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class PasscodeErrorMessage extends StatelessWidget {
  final bool showError;
  final String errorMessage;

  const PasscodeErrorMessage({
    super.key,
    required this.showError,
    required this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    if (!showError || errorMessage.isEmpty) return const SizedBox.shrink();

    final colors = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: colors.errorContainer.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.error.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: colors.error.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: colors.error),
          8.horizontalSpace,
          Flexible(
            child: Text(
              errorMessage,
              style: TextStyle(
                color: colors.onErrorContainer,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
