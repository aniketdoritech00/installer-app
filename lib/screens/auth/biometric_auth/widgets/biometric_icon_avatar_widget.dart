import 'package:di_cqur/core/utils/app_exports.dart';

class BiometricIconAvatarWidget extends StatelessWidget {
  final IconData icon;
  final bool isAuthenticating;
  final bool isError;

  const BiometricIconAvatarWidget({
    super.key,
    required this.icon,
    required this.isAuthenticating,
    required this.isError,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final primary = isError ? colorScheme.error : colorScheme.primary;

    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer Glow Pulse Ring
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: primary.commonOpacity(0.08),
            boxShadow: [
              BoxShadow(
                color: primary.commonOpacity(isError ? 0.25 : 0.18),
                blurRadius: 30,
                spreadRadius: 6,
              ),
            ],
          ),
        ),

        // Inner Icon Container
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: isError
                  ? [colorScheme.errorContainer, colorScheme.error.commonOpacity(0.2)]
                  : [
                      colorScheme.primaryContainer,
                      colorScheme.primary.commonOpacity(0.12),
                    ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: primary.commonOpacity(0.35),
              width: 1.8,
            ),
          ),
          child: Icon(
            icon,
            size: 46,
            color: primary,
          ),
        ),

        // Authenticating Progress Ring
        if (isAuthenticating)
          SizedBox(
            width: 104,
            height: 104,
            child: CircularProgressIndicator(
              strokeWidth: 3.5,
              valueColor: AlwaysStoppedAnimation<Color>(primary),
            ),
          ),
      ],
    );
  }
}
