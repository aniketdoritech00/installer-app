import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/auth/biometric_auth/biometric_auth_presentation.dart';

class BiometricAuthCard extends StatelessWidget {
  final VoidCallback onSuccess;
  final VoidCallback? onFallback;

  const BiometricAuthCard({
    super.key,
    required this.onSuccess,
    this.onFallback,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<BiometricAuthCubit>(
      create: (_) => sl<BiometricAuthCubit>()..checkBiometrics(),
      child: _BiometricAuthView(onSuccess: onSuccess, onFallback: onFallback),
    );
  }
}

class _BiometricAuthView extends StatefulWidget {
  final VoidCallback onSuccess;
  final VoidCallback? onFallback;

  const _BiometricAuthView({required this.onSuccess, this.onFallback});

  @override
  State<_BiometricAuthView> createState() => _BiometricAuthViewState();
}

class _BiometricAuthViewState extends State<_BiometricAuthView>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.92,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _controller.forward();
  }

  void _resetAnimation() {
    _controller
      ..reset()
      ..forward();
  }

  void _showSuccessAnimation() {
    _controller.reverse().then((_) => widget.onSuccess());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: BlocConsumer<BiometricAuthCubit, BiometricAuthState>(
        listener: (context, state) {
          if (state.isSuccess) {
            HapticFeedback.lightImpact();
            _showSuccessAnimation();
          } else if (state.status == BiometricAuthStatus.canceled) {
            _resetAnimation();
          } else if (state.isFailure) {
            HapticFeedback.heavyImpact();
          }
        },
        builder: (context, state) {
          final cubit = context.read<BiometricAuthCubit>();
          final biometricText = state.biometricLabel;
          final biometricIcon = state.biometricIcon;

          return CommonContainer(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: dark
                    ? [
                        colorScheme.surfaceContainerHighest.commonOpacity(0.5),
                        colorScheme.surface,
                      ]
                    : [
                        colorScheme.primaryContainer.commonOpacity(0.30),
                        colorScheme.surface,
                      ],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _opacityAnimation.value,
                        child: Transform.scale(
                          scale: _scaleAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Main Modern Glass Card
                        CommonContainer(
                          width: double.infinity,
                          constraints: const BoxConstraints(maxWidth: 420),
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: dark
                                ? colorScheme.surfaceContainerHighest
                                      .commonOpacity(0.50)
                                : colorScheme.surface,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: state.isFailure
                                  ? colorScheme.error.commonOpacity(0.35)
                                  : colorScheme.primary.commonOpacity(0.15),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.commonOpacity(
                                  dark ? 0.25 : 0.06,
                                ),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Top Tag Badge
                              CommonContainer(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.commonOpacity(
                                    0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'BIOMETRIC AUTHENTICATION',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              ),
                              24.verticalSpace,

                              // Glowing Pulse Icon Avatar
                              BiometricIconAvatarWidget(
                                icon: biometricIcon,
                                isAuthenticating: state.isAuthenticating,
                                isError: state.isFailure,
                              ),
                              28.verticalSpace,

                              Text(
                                'Welcome Back',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              8.verticalSpace,
                              Text(
                                state.isFailure
                                    ? (state.errorMessage ??
                                          'Authentication failed. Please try again.')
                                    : 'Scan $biometricText to securely access your account',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: state.isFailure
                                      ? colorScheme.error
                                      : colorScheme.onSurfaceVariant,
                                  fontWeight: state.isFailure
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  height: 1.35,
                                ),
                              ),
                              28.verticalSpace,

                              // Primary Authenticate Button
                              CommandGlassButton(
                                label: state.isAuthenticating
                                    ? 'Scanning $biometricText...'
                                    : 'Authenticate with $biometricText',
                                icon: biometricIcon,
                                loading: state.isAuthenticating,
                                onPressed: () => cubit.authenticate(),
                                size: GlassButtonSize.medium,
                              ),
                              16.verticalSpace,

                              // OR Divider
                              Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: colorScheme.outlineVariant
                                          .commonOpacity(0.5),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    child: Text(
                                      'OR',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant
                                                .commonOpacity(0.60),
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: colorScheme.outlineVariant
                                          .commonOpacity(0.5),
                                    ),
                                  ),
                                ],
                              ),
                              16.verticalSpace,

                              // Passcode Fallback Button
                              CommandGlassButton(
                                label: 'Use Passcode Instead',
                                icon: Icons.pin_rounded,
                                variant: GlassButtonVariant.glass,
                                onPressed: widget.onFallback,
                                size: GlassButtonSize.medium,
                              ),
                              20.verticalSpace,

                              // Security Indicator Tag
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: 14,
                                    color: colorScheme.onSurfaceVariant
                                        .commonOpacity(0.60),
                                  ),
                                  6.horizontalSpace,
                                  Text(
                                    'Encrypted & Stored Locally',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11,
                                      color: colorScheme.onSurfaceVariant
                                          .commonOpacity(0.60),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        32.verticalSpace,
                        const BiometricFooterBrandingWidget(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
