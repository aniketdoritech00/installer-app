import 'package:di_cqur/core/app_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../helper/biometric_helper.dart';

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
    if (_availableBiometrics.contains(BiometricType.face))
      return Icons.face_retouching_natural;
    if (_availableBiometrics.contains(BiometricType.iris))
      return Icons.remove_red_eye;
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
              colorScheme.primaryContainer.withOpacity(0.3),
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
                    shadowColor: colorScheme.shadow.withOpacity(0.1),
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
                                  : colorScheme.primaryContainer.withOpacity(
                                      0.4,
                                    ),
                              boxShadow: [
                                BoxShadow(
                                  color: colorScheme.primary.withOpacity(0.1),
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
                          const SizedBox(height: 32),
                          Text(
                            'Welcome Back',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _showError
                                ? _errorMessage
                                : 'Use ${_getBiometricText()} to access your account',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 32),
                          // Authenticate Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isAuthenticating
                                  ? null
                                  : _authenticate,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: colorScheme.primary,
                                foregroundColor: colorScheme.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: _isAuthenticating
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(_getBiometricIcon(), size: 20),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Authenticate with ${_getBiometricText()}',
                                        ),
                                      ],
                                    ),
                            ),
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
                          const SizedBox(height: 16),
                          // Passcode Fallback
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: _usePasscode,
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: colorScheme.outline),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text('Use Passcode Instead'),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.security,
                                size: 16,
                                color: colorScheme.outline,
                              ),
                              const SizedBox(width: 8),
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
                  const SizedBox(height: 40),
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
                        color: colorScheme.outlineVariant.withOpacity(0.5),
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
                        const SizedBox(width: 12),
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
                  const SizedBox(height: 20),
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

// import 'package:di_cqur/core/app_config.dart';
// import 'package:di_cqur/views/passcode_screen.dart';
// import 'package:di_cqur/views/user_register_update.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:local_auth/local_auth.dart';
// import 'package:page_transition/page_transition.dart';
//
// class BiometricAuthCard extends StatefulWidget {
//   final VoidCallback onSuccess;
//   final VoidCallback? onFallback;
//
//   const BiometricAuthCard({
//     super.key,
//     required this.onSuccess,
//     this.onFallback,
//   });
//
//   @override
//   State<BiometricAuthCard> createState() => _BiometricAuthCardState();
// }
//
// class _BiometricAuthCardState extends State<BiometricAuthCard>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _scaleAnimation;
//   late Animation<double> _opacityAnimation;
//
//   final LocalAuthentication _localAuth = LocalAuthentication();
//   bool _isAuthenticating = false;
//   bool _showError = false;
//   String _errorMessage = '';
//   List<BiometricType> _availableBiometrics = [];
//
//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       duration: const Duration(milliseconds: 500),
//       vsync: this,
//     );
//
//     _scaleAnimation = Tween<double>(
//       begin: 0.9,
//       end: 1.0,
//     ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
//
//     _opacityAnimation = Tween<double>(
//       begin: 0.0,
//       end: 1.0,
//     ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
//
//     _controller.forward();
//     _checkBiometrics();
//   }
//
//   Future<void> _checkBiometrics() async {
//     try {
//       final canAuthenticate = await _localAuth.canCheckBiometrics;
//       if (canAuthenticate) {
//         _availableBiometrics = await _localAuth.getAvailableBiometrics();
//       }
//     } catch (e) {
//       print('Error checking biometrics: $e');
//     }
//   }
//
//   Future<void> _authenticate() async {
//     setState(() {
//       _isAuthenticating = true;
//       _showError = false;
//     });
//
//     try {
//       final authenticated = await _localAuth.authenticate(
//         localizedReason: 'Authenticate to access your account',
//         biometricOnly: true,
//         sensitiveTransaction: true,
//       );
//
//       if (authenticated) {
//         HapticFeedback.lightImpact();
//         _showSuccessAnimation();
//       } else {
//         //  User tapped CANCEL
//         _resetToInitialState();
//       }
//     } on PlatformException catch (e) {
//       if (e.code == 'UserCanceled' || e.code == 'AuthenticationCanceled') {
//         // Cancel pressed → stay on same screen
//         _resetToInitialState();
//       } else {
//         // Genuine biometric error
//         setState(() {
//           _showError = true;
//           _errorMessage = _getErrorMessage(e.code);
//           _isAuthenticating = false;
//         });
//         HapticFeedback.heavyImpact();
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isAuthenticating = false;
//         });
//       }
//     }
//   }
//
//   void _resetToInitialState() {
//     setState(() {
//       _isAuthenticating = false;
//       _showError = false;
//       _errorMessage = '';
//     });
//
//     // Reset animation cleanly
//     _controller
//       ..reset()
//       ..forward();
//   }
//
//   String _getErrorMessage(String code) {
//     switch (code) {
//       case 'PasscodeNotSet':
//         return 'Please set up a passcode on your device';
//       case 'NotEnrolled':
//         return 'No biometrics enrolled on this device';
//       case 'NotAvailable':
//         return 'Biometrics not available';
//       case 'LockedOut':
//         return 'Too many failed attempts. Try again later';
//       case 'PermanentlyLockedOut':
//         return 'Biometrics permanently locked. Use passcode';
//       default:
//         return 'Authentication failed. Please try again';
//     }
//   }
//
//   void _showSuccessAnimation() {
//     _controller.reverse().then((_) {
//       widget.onSuccess();
//     });
//   }
//
//   void _usePasscode() {
//     if (widget.onFallback != null) {
//       widget.onFallback!();
//     }
//   }
//
//
//
//   IconData _getBiometricIcon() {
//     if (_availableBiometrics.contains(BiometricType.face)) {
//       return Icons.face_retouching_natural;
//     } else if (_availableBiometrics.contains(BiometricType.iris)) {
//       return Icons.remove_red_eye;
//     } else if (_availableBiometrics.contains(BiometricType.fingerprint)) {
//       return Icons.fingerprint;
//     }
//     return Icons.lock_outline;
//   }
//
//   String _getBiometricText() {
//     if (_availableBiometrics.contains(BiometricType.face)) {
//       return 'Face ID';
//     } else if (_availableBiometrics.contains(BiometricType.iris)) {
//       return 'Iris Scan';
//     } else if (_availableBiometrics.contains(BiometricType.fingerprint)) {
//       return 'Fingerprint';
//     }
//     return 'Biometric';
//   }
//
//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: _controller,
//       builder: (context, child) {
//         return Opacity(
//           opacity: _opacityAnimation.value,
//           child: Transform.scale(scale: _scaleAnimation.value, child: child),
//         );
//       },
//       child: Container(
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//             colors: [Colors.deepPurple.shade50, Colors.blue.shade50],
//           ),
//         ),
//         child: Center(
//           child: SingleChildScrollView(
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 // Main Card
//                 Card(
//                   elevation: 8,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(24),
//                   ),
//                   child: Container(
//                     width: MediaQuery.of(context).size.width * 0.9,
//                     padding: const EdgeInsets.all(32),
//                     child: Column(
//                       children: [
//                         // Animated Icon
//                         AnimatedContainer(
//                           duration: const Duration(milliseconds: 300),
//                           padding: const EdgeInsets.all(20),
//                           decoration: BoxDecoration(
//                             shape: BoxShape.circle,
//                             gradient: LinearGradient(
//                               colors: _showError
//                                   ? [
//                                       Colors.red.shade100,
//                                       Colors.orange.shade100,
//                                     ]
//                                   : _isAuthenticating
//                                   ? [
//                                       Colors.blue.shade100,
//                                       Colors.purple.shade100,
//                                     ]
//                                   : [
//                                       Colors.deepPurple.shade100,
//                                       Colors.blue.shade100,
//                                     ],
//                             ),
//                             boxShadow: [
//                               BoxShadow(
//                                 color: Colors.deepPurple.withOpacity(0.2),
//                                 blurRadius: 20,
//                                 spreadRadius: 2,
//                               ),
//                             ],
//                           ),
//                           child: Stack(
//                             alignment: Alignment.center,
//                             children: [
//                               Icon(
//                                 _getBiometricIcon(),
//                                 size: 64,
//                                 color: _showError
//                                     ? Colors.red
//                                     : _isAuthenticating
//                                     ? Colors.blue
//                                     : Colors.blueAccent,
//                               ),
//                               if (_isAuthenticating)
//                                 SizedBox(
//                                   width: 80,
//                                   height: 80,
//                                   child: CircularProgressIndicator(
//                                     strokeWidth: 3,
//                                     valueColor: AlwaysStoppedAnimation<Color>(
//                                       Colors.blue,
//                                     ),
//                                   ),
//                                 ),
//                             ],
//                           ),
//                         ),
//
//                         const SizedBox(height: 32),
//
//                         // Title
//                         Text(
//                           'Welcome Back',
//                           style: TextStyle(
//                             fontSize: 28,
//                             fontWeight: FontWeight.w700,
//                             color: Colors.grey.shade800,
//                           ),
//                         ),
//
//                         const SizedBox(height: 12),
//
//                         // Subtitle
//                         Text(
//                           _showError
//                               ? _errorMessage
//                               : 'Use ${_getBiometricText()} to access your account',
//                           textAlign: TextAlign.center,
//                           style: TextStyle(
//                             fontSize: 16,
//                             color: Colors.grey.shade600,
//                             height: 1.5,
//                           ),
//                         ),
//
//                         const SizedBox(height: 32),
//
//                         // Authenticate Button
//                         SizedBox(
//                           width: double.infinity,
//                           child: ElevatedButton(
//                             onPressed: _isAuthenticating ? null : _authenticate,
//                             style: ElevatedButton.styleFrom(
//                               // backgroundColor: Colors.deepPurple,
//                               foregroundColor: Colors.white,
//                               padding: const EdgeInsets.symmetric(vertical: 18),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(16),
//                               ),
//                               elevation: 2,
//                               shadowColor: Colors.deepPurple.withOpacity(0.3),
//                             ),
//                             child: _isAuthenticating
//                                 ? Row(
//                                     mainAxisAlignment: MainAxisAlignment.center,
//                                     children: [
//                                       SizedBox(
//                                         width: 20,
//                                         height: 20,
//                                         child: CircularProgressIndicator(
//                                           strokeWidth: 2,
//                                           color: Colors.white,
//                                         ),
//                                       ),
//                                       const SizedBox(width: 12),
//                                       const Text('Authenticating...'),
//                                     ],
//                                   )
//                                 : Row(
//                                     mainAxisAlignment: MainAxisAlignment.center,
//                                     children: [
//                                       Icon(_getBiometricIcon()),
//                                       const SizedBox(width: 12),
//                                       Text(
//                                         'Authenticate with ${_getBiometricText()}',
//                                       ),
//                                     ],
//                                   ),
//                           ),
//                         ),
//
//                         const SizedBox(height: 16),
//
//                         // OR Divider
//                         Row(
//                           children: [
//                             Expanded(
//                               child: Divider(color: Colors.grey.shade300),
//                             ),
//                             Padding(
//                               padding: const EdgeInsets.symmetric(
//                                 horizontal: 16,
//                               ),
//                               child: Text(
//                                 'OR',
//                                 style: TextStyle(
//                                   color: Colors.grey.shade500,
//                                   fontWeight: FontWeight.w500,
//                                 ),
//                               ),
//                             ),
//                             Expanded(
//                               child: Divider(color: Colors.grey.shade300),
//                             ),
//                           ],
//                         ),
//
//                         const SizedBox(height: 16),
//
//                         // Passcode Fallback
//                         SizedBox(
//                           width: double.infinity,
//                           child: OutlinedButton(
//                             onPressed: _usePasscode,
//                             style: OutlinedButton.styleFrom(
//                               side: BorderSide(color: Colors.grey.shade300),
//                               padding: const EdgeInsets.symmetric(vertical: 18),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(16),
//                               ),
//                               backgroundColor: Colors.transparent,
//                             ),
//                             child: const Text('Use Passcode Instead'),
//                           ),
//                         ),
//
//                         const SizedBox(height: 8),
//
//                         // Privacy Note
//                         Padding(
//                           padding: const EdgeInsets.only(top: 16),
//                           child: Row(
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             children: [
//                               Icon(
//                                 Icons.security,
//                                 size: 16,
//                                 color: Colors.grey.shade500,
//                               ),
//                               const SizedBox(width: 8),
//                               Text(
//                                 'Your data is stored securely',
//                                 style: TextStyle(
//                                   fontSize: 12,
//                                   color: Colors.grey.shade500,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//
//                 // App Logo/Brand
//                 const SizedBox(height: 40),
//                 Container(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 24,
//                     vertical: 12,
//                   ),
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     borderRadius: BorderRadius.circular(16),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black.withOpacity(0.05),
//                         blurRadius: 10,
//                         offset: const Offset(0, 5),
//                       ),
//                     ],
//                   ),
//                   child: Row(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       Icon(
//                         Icons.cloud_circle_outlined,
//                         color: Colors.deepPurple,
//                         size: 24,
//                       ),
//                       const SizedBox(width: 12),
//                       Text(
//                         'Di-CQUR',
//                         style: TextStyle(
//                           fontSize: 20,
//                           fontWeight: FontWeight.w700,
//                           color: Colors.deepPurple,
//                           letterSpacing: 1,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//
//                 // Version Info
//                 const SizedBox(height: 20),
//                 Text(
//                   "${AppConfig.version}",
//                   style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
