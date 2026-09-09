import 'package:local_auth/local_auth.dart';
import '../helper/biometric_helper.dart';
import '../utils/app_exports.dart';

class BiometricAuthCard extends StatefulWidget {
  final VoidCallback onSuccess;
  final VoidCallback? onFallback;

  const BiometricAuthCard({
    super.key,
    required this.onSuccess,
    this.onFallback,
  });

  @override
  State<BiometricAuthCard> createState() => _BiometricAuthCardState();
}

class _BiometricAuthCardState extends State<BiometricAuthCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isAuthenticating = false;
  bool _showError = false;
  String _errorMessage = '';
  List<BiometricType> _availableBiometrics = [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.9,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));

    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _controller.forward();
    _checkBiometrics();
  }

  // --- Logic remains unchanged ---
  Future<void> _checkBiometrics() async {
    try {
      final biometricStatus = await checkBiometricStatus();

      if (biometricStatus == BiometricStatus.available &&
          biometricStatus != BiometricStatus.notEnrolled) {
        _availableBiometrics = await _localAuth.getAvailableBiometrics();
      } else {
        _availableBiometrics = [];
      }
    } catch (e) {
      debugPrint('Error checking biometrics: $e');
      _availableBiometrics = [];
    }
  }

  Future<void> _authenticate() async {
    setState(() {
      _isAuthenticating = true;
      _showError = false;
    });

    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Authentication required for access.',
        biometricOnly: false,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );

      if (authenticated) {
        HapticFeedback.lightImpact();
        _showSuccessAnimation();
      } else {
        _resetToInitialState();
      }
    } on PlatformException catch (e) {
      if (e.code == 'UserCanceled' || e.code == 'AuthenticationCanceled') {
        _resetToInitialState();
      } else {
        setState(() {
          _showError = true;
          _errorMessage = _getErrorMessage(e.code);
          _isAuthenticating = false;
        });
        HapticFeedback.heavyImpact();
      }
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
    }
  }

  void _resetToInitialState() {
    setState(() {
      _isAuthenticating = false;
      _showError = false;
      _errorMessage = '';
    });
    _controller
      ..reset()
      ..forward();
  }

  String _getErrorMessage(String code) {
    switch (code) {
      case 'PasscodeNotSet':
        return 'Please set up a passcode on your device';
      case 'NotEnrolled':
        return 'No biometrics enrolled on this device';
      case 'NotAvailable':
        return 'Biometrics not available';
      case 'LockedOut':
        return 'Too many failed attempts. Try again later';
      case 'PermanentlyLockedOut':
        return 'Biometrics permanently locked. Use passcode';
      default:
        return 'Authentication failed. Please try again';
    }
  }

  void _showSuccessAnimation() {
    _controller.reverse().then((_) => widget.onSuccess());
  }

  void _usePasscode() {
    if (widget.onFallback != null) widget.onFallback!();
  }

  IconData _getBiometricIcon() {
    if (_availableBiometrics.contains(BiometricType.face)) {
      return Icons.face_retouching_natural;
    }
    if (_availableBiometrics.contains(BiometricType.iris)) {
      return Icons.remove_red_eye;
    }
    return Icons.fingerprint;
  }

  String _getBiometricText() {
    if (_availableBiometrics.contains(BiometricType.face)) return 'Face ID';
    if (_availableBiometrics.contains(BiometricType.iris)) return 'Iris Scan';
    return 'Fingerprint';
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

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.primaryContainer.commonOpacity(0.3),
              colorScheme.surface,
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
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
                  // Main Card
                  Card(
                    elevation: 4,
                    shadowColor: colorScheme.shadow.commonOpacity(0.1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Animated Icon Container
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _showError
                                  ? colorScheme.errorContainer
                                  : colorScheme.primaryContainer.commonOpacity(
                                      0.4,
                                    ),
                              boxShadow: [
                                BoxShadow(
                                  color: colorScheme.primary.commonOpacity(0.1),
                                  blurRadius: 20,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(
                                  _getBiometricIcon(),
                                  size: 64,
                                  color: _showError
                                      ? colorScheme.error
                                      : colorScheme.primary,
                                ),
                                if (_isAuthenticating)
                                  SizedBox(
                                    width: 80,
                                    height: 80,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 3,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        colorScheme.primary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          32.verticalSpace,
                          Text(
                            'Welcome Back',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          12.verticalSpace,
                          Text(
                            _showError
                                ? _errorMessage
                                : 'Use ${_getBiometricText()} to access your account',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          32.verticalSpace,
                          // Authenticate Button
                          AppButton(
                            text: 'Authenticate with ${_getBiometricText()}',
                            icon: _getBiometricIcon(),
                            isLoading: _isAuthenticating,
                            onPressed: _authenticate,
                            height: 56,
                            borderRadius: 16,
                          ),
                          const SizedBox(height: 16),
                          // OR Divider
                          Row(
                            children: [
                              Expanded(
                                child: Divider(
                                  color: colorScheme.outlineVariant,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(
                                  'OR',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colorScheme.outline,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(
                                  color: colorScheme.outlineVariant,
                                ),
                              ),
                            ],
                          ),
                          16.verticalSpace,
                          // Passcode Fallback
                          AppButton(
                            text: 'Use Passcode Instead',
                            style: AppButtonStyle.outlined,
                            onPressed: _usePasscode,
                            height: 56,
                            borderRadius: 16,
                            foregroundColor: colorScheme.onSurface,
                            backgroundColor: colorScheme.outline,
                          ),
                          16.verticalSpace,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.security,
                                size: 16,
                                color: colorScheme.outline,
                              ),
                              8.horizontalSpace,
                              Text(
                                'Your data is stored securely',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.outline,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  40.verticalSpace,
                  // Branding
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: colorScheme.outlineVariant.commonOpacity(0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_circle_outlined,
                          color: colorScheme.primary,
                          size: 24,
                        ),
                        12.horizontalSpace,
                        Text(
                          'Di-CQUR',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  20.verticalSpace,
                  Text(
                    AppConfig.version,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
