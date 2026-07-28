import 'package:di_cqur/utils/app_exports.dart';
import '../repository/auth_db_service.dart';

class PasscodeScreen extends StatefulWidget {
  final VoidCallback onSuccess;

  // final bool isSetupMode;
  final String? storedPasscode;

  const PasscodeScreen({
    super.key,
    required this.onSuccess,
    // this.isSetupMode = false,
    this.storedPasscode,
  });

  @override
  State<PasscodeScreen> createState() => _PasscodeScreenState();
}

class _PasscodeScreenState extends State<PasscodeScreen>
    with SingleTickerProviderStateMixin {
  List<String> enteredPasscode = [];
  List<String> confirmPasscode = [];
  bool isConfirming = false;
  bool showError = false;
  String errorMessage = '';
  late AnimationController _shakeController;
  int remainingAttempts = 5;
  bool obscurePasscode = true;
  String? storedPasscode;

  @override
  void initState() {
    super.initState();
    _loadPasscode();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  Future<void> _loadPasscode() async {
    storedPasscode = await AuthDbService.getStoredPasscode();
    setState(() {});
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _onNumberPressed(String number) {
    HapticFeedback.lightImpact();
    setState(() {
      showError = false;
      errorMessage = '';

      final target = isConfirming ? confirmPasscode : enteredPasscode;

      if (target.length < 4) {
        target.add(number);
        if (target.length == 4) {
          // widget.isSetupMode
          //   ? (isConfirming ? _confirmPasscode() : _startConfirmation())
          _verifyPasscode();
        }
      }
    });
  }

  void _onDeletePressed() {
    HapticFeedback.lightImpact();
    setState(() {
      showError = false;
      errorMessage = '';
      final target = isConfirming ? confirmPasscode : enteredPasscode;
      if (target.isNotEmpty) target.removeLast();
    });
  }

  void _startConfirmation() {
    Future.delayed(const Duration(milliseconds: 300), () {
      setState(() => isConfirming = true);
    });
  }

  void _verifyPasscode() {
    final entered = enteredPasscode.join();
    if (entered == widget.storedPasscode || entered == storedPasscode) {
      _onSuccess();
    } else {
      remainingAttempts--;
      _onError('Incorrect passcode. Try again.');
      if (remainingAttempts <= 0) _lockOut();
    }
  }

  void _confirmPasscode() {
    if (enteredPasscode.join() == confirmPasscode.join()) {
      _onSuccess();
    } else {
      _onError('Passcodes do not match.');
      _reset();
    }
  }

  void _onSuccess() {
    HapticFeedback.heavyImpact();
    widget.onSuccess();
  }

  void _onError(String msg) {
    HapticFeedback.heavyImpact();
    setState(() {
      showError = true;
      errorMessage = msg;
    });
    _shakeController.forward(from: 0);
  }

  void _reset() {
    setState(() {
      enteredPasscode.clear();
      confirmPasscode.clear();
      isConfirming = false;
    });
  }

  void _lockOut() {
    setState(() {
      showError = true;
      errorMessage = 'Too many attempts. Try again later.';
    });
  }

  void _toggleObscure() {
    setState(() => obscurePasscode = !obscurePasscode);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final current = isConfirming ? confirmPasscode : enteredPasscode;
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      body: Container(
        height: double.infinity,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [colors.surface, colors.surfaceVariant]
                : [
                    colors.primary.withOpacity(0.08),
                    colors.secondary.withOpacity(0.08),
                  ],
          ),
        ),
        // return Scaffold(
        //   body: Container(
        //     decoration: BoxDecoration(
        //       gradient: LinearGradient(
        //         begin: Alignment.topCenter,
        //         end: Alignment.bottomCenter,
        //         colors: isDark
        //             ? [colors.surface, colors.surfaceVariant]
        //             : [
        //                 colors.primary.withOpacity(0.08),
        //                 colors.secondary.withOpacity(0.08),
        //               ],
        //       ),
        //     ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        20.verticalSpace,
                        AnimatedBuilder(
                          animation: _shakeController,
                          builder: (_, child) => Transform.translate(
                            offset: Offset(
                              showError ? 10 * (_shakeController.value - 0.5) : 0,
                              0,
                            ),
                            child: child,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: showError
                                  ? colors.errorContainer
                                  : colors.surface,
                              boxShadow: [
                                BoxShadow(
                                  color: colors.shadow.withOpacity(0.15),
                                  blurRadius: 20,
                                ),
                              ],
                            ),
                            child: Icon(
                              showError
                                  ? Icons.error_outline
                                  : isConfirming
                                  ? Icons.lock_reset
                                  : Icons.lock_outline,
                              size: 64,
                              color: showError ? colors.error : colors.primary,
                            ),
                          ),
                        ),
                    
                        const SizedBox(height: 32),
                    
                        Text(
                          // widget.isSetupMode
                          //     ? (isConfirming ? 'Confirm Passcode' : 'Set Passcode')
                          // :
                          'Enter Passcode',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    
                        const SizedBox(height: 12),
                    
                        Text(
                          // widget.isSetupMode
                          //     ? 'Create a 4-digit passcode'
                          //     :
                          'Enter your 4-digit passcode',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    
                        if (showError) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.errorContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              errorMessage,
                              style: TextStyle(color: colors.onErrorContainer),
                            ),
                          ),
                        ],
                    
                        const SizedBox(height: 32),
                    
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(4, (i) {
                            final filled = i < current.length;
                            return Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: filled
                                    ? colors.primary
                                    : colors.outlineVariant,
                              ),
                              child: obscurePasscode || !filled
                                  ? null
                                  : Center(
                                      child: Text(
                                        current[i],
                                        style: TextStyle(color: colors.onPrimary),
                                      ),
                                    ),
                            );
                          }),
                        ),
                    
                        //if (!widget.isSetupMode) ...[
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: _toggleObscure,
                          icon: Icon(
                            obscurePasscode
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          label: Text(
                            obscurePasscode ? 'Show numbers' : 'Hide numbers',
                          ),
                        ),
                    
                        //  ],
                        const SizedBox(height: 24),
                    
                        // if (storedPasscode == null)
                        //   Padding(
                        //     padding: const EdgeInsets.all(12.0),
                        //     child: ElevatedButton(
                        //       onPressed: _registerUser,
                        //       style: ElevatedButton.styleFrom(
                        //         // backgroundColor: Colors.blue,
                        //         // foregroundColor: Colors.white,
                        //         elevation: 4,
                        //         padding: const EdgeInsets.symmetric(
                        //           horizontal: 24,
                        //           vertical: 14,
                        //         ),
                        //         shape: RoundedRectangleBorder(
                        //           borderRadius: BorderRadius.circular(
                        //             16,
                        //           ), // ✅ rounded corner
                        //         ),
                        //       ),
                        //       child: const Text(
                        //         'Register user',
                        //         style: TextStyle(
                        //           fontSize: 16,
                        //           fontWeight: FontWeight.w600,
                        //         ),
                        //       ),
                        //     ),
                        //   ),
                        // TextButton(
                        //   onPressed: _registerUser,
                        //   child: const Text('Register user'),
                        // ),
                      ],
                    ),
                  ),
                ),
                GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 3,
                  crossAxisSpacing: 18,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.7,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    ...List.generate(
                      9,
                      (i) => _NumberButton(
                        label: '${i + 1}',
                        onTap: () =>
                            (widget.storedPasscode != null ||
                                storedPasscode != null)
                            ? _onNumberPressed('${i + 1}')
                            : (setState(() {
                                showError = true;
                                errorMessage = 'Please register first.';
                              })),
                      ),
                    ),
                    const SizedBox.shrink(),
                    _NumberButton(
                      label: '0',
                      onTap: () =>
                          (widget.storedPasscode != null ||
                              storedPasscode != null)
                          ? _onNumberPressed('0')
                          : (setState(() {
                              showError = true;
                              errorMessage = 'Please register first';
                            })),
                    ),
                    _NumberButton(
                      icon: Icons.backspace_outlined,
                      onTap: _onDeletePressed,
                    ),
                  ],
                ),
                20.verticalSpace,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback onTap;

  const _NumberButton({this.label, this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: colors.shadow.withOpacity(0.1), blurRadius: 8),
          ],
        ),
        child: Center(
          child: label != null
              ? Text(
                  label!,
                  style: TextStyle(fontSize: 26, color: colors.onSurface),
                )
              : Icon(icon, color: colors.onSurfaceVariant),
        ),
      ),
    );
  }
}

// import 'package:di_cqur/views/user_register_update.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import '../db/db_model/auth_setting_mosel.dart';
// import '../repository/auth_db_service.dart';
//
// class PasscodeScreen extends StatefulWidget {
//   final VoidCallback onSuccess;
//   //final VoidCallback onBackToBiometric;
//   final bool isSetupMode; // For setting up new passcode
//   final String? storedPasscode; // For verification mode
//
//   const PasscodeScreen({
//     super.key,
//     required this.onSuccess,
//     //required this.onBackToBiometric,
//     this.isSetupMode = false,
//     this.storedPasscode,
//   });
//
//   @override
//   State<PasscodeScreen> createState() => _PasscodeScreenState();
// }
//
// class _PasscodeScreenState extends State<PasscodeScreen>
//     with SingleTickerProviderStateMixin {
//   List<String> enteredPasscode = [];
//   List<String> confirmPasscode = [];
//
//   bool isConfirming = false;
//   bool showError = false;
//   String errorMessage = '';
//   late AnimationController _shakeController;
//   int remainingAttempts = 5;
//   bool obscurePasscode = true;
//   String? storedPasscode;
//
//   @override
//   void initState() {
//     super.initState();
//     _loadPasscode();
//     _shakeController = AnimationController(
//       duration: const Duration(milliseconds: 500),
//       vsync: this,
//     );
//   }
//   Future<void> _loadPasscode() async {
//     storedPasscode = await AuthDbService.getStoredPasscode();
//     setState(() {});
//   }
//   @override
//   void dispose() {
//     _shakeController.dispose();
//     super.dispose();
//   }
//
//   void _onNumberPressed(String number) {
//     HapticFeedback.lightImpact();
//     setState(() {
//       if (showError) {
//         showError = false;
//         errorMessage = '';
//       }
//
//       if (!isConfirming) {
//         if (enteredPasscode.length < 4) {
//           enteredPasscode.add(number);
//           if (enteredPasscode.length == 4) {
//             if (widget.isSetupMode) {
//               _startConfirmation();
//             } else {
//               _verifyPasscode();
//             }
//           }
//         }
//       } else {
//         if (confirmPasscode.length < 4) {
//           confirmPasscode.add(number);
//           if (confirmPasscode.length == 4) {
//             _confirmPasscode();
//           }
//         }
//       }
//     });
//   }
//   Future<void> _registerUser() async {
//     final bool success = await Navigator.push(
//       context,
//       MaterialPageRoute(builder: (_) => const UserFormPage()),
//     );
//     if(success){
//       _loadPasscode();
//     }
//
//   }
//
//
//   void _onDeletePressed() {
//     HapticFeedback.lightImpact();
//     setState(() {
//       if (showError) {
//         showError = false;
//         errorMessage = '';
//       }
//
//       if (!isConfirming) {
//         if (enteredPasscode.isNotEmpty) {
//           enteredPasscode.removeLast();
//         }
//       } else {
//         if (confirmPasscode.isNotEmpty) {
//           confirmPasscode.removeLast();
//         }
//       }
//     });
//   }
//
//   void _startConfirmation() {
//     Future.delayed(const Duration(milliseconds: 300), () {
//       setState(() {
//         isConfirming = true;
//       });
//     });
//   }
//
//   void _verifyPasscode() {
//     final enteredCode = enteredPasscode.join();
//     print("saved passcode ${storedPasscode}");
//     if (widget.storedPasscode == enteredCode || storedPasscode ==enteredCode) {
//       _onSuccess();
//     } else {
//       _onError('Incorrect passcode. Try again.');
//       remainingAttempts--;
//       if (remainingAttempts <= 0) {
//         _lockOut();
//       }
//     }
//   }
//
//   void _confirmPasscode() {
//     final firstCode = enteredPasscode.join();
//     final secondCode = confirmPasscode.join();
//
//     if (firstCode == secondCode) {
//       // Save passcode here (use secure storage like flutter_secure_storage)
//       _savePasscode(firstCode);
//       _onSuccess();
//     } else {
//       _onError('Passcodes do not match. Try again.');
//       _resetPasscode();
//     }
//   }
//
//   Future<void> _savePasscode(String passcode) async {
//     // Implement secure storage
//     // await FlutterSecureStorage().write(key: 'app_passcode', value: passcode);
//   }
//
//   void _onSuccess() {
//     HapticFeedback.heavyImpact();
//     widget.onSuccess();
//   }
//
//   void _onError(String message) {
//     HapticFeedback.heavyImpact();
//     setState(() {
//       showError = true;
//       errorMessage = message;
//     });
//     _shakeController.forward(from: 0);
//   }
//
//   void _resetPasscode() {
//     setState(() {
//       enteredPasscode.clear();
//       confirmPasscode.clear();
//       isConfirming = false;
//     });
//   }
//
//   void _lockOut() {
//     setState(() {
//       errorMessage = 'Too many attempts. Try again in 30 minutes.';
//       showError = true;
//     });
//     // Implement lockout logic
//   }
//
//   void _toggleObscurePasscode() {
//     setState(() {
//       obscurePasscode = !obscurePasscode;
//     });
//   }
//
//   void _forgotPasscode() {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Forgot Passcode?'),
//         content: const Text(
//           'For security reasons, you need to reset your passcode. '
//               'This will require additional verification.',
//         ),
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text('Cancel'),
//           ),
//           ElevatedButton(
//             onPressed: () {
//               Navigator.pop(context);
//               // Navigate to reset passcode flow
//             },
//             child: const Text('Reset'),
//           ),
//         ],
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Container(
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//             colors: [Colors.deepPurple.shade50, Colors.blue.shade50],
//           ),
//         ),
//         child: SafeArea(
//           child: Column(
//             children: [
//               // Back Button
//               // if (widget.storedPasscode !=null || storedPasscode != null)
//               //   Padding(
//               //     padding: const EdgeInsets.all(16),
//               //     child: Row(
//               //       children: [
//               //         IconButton(
//               //           onPressed: () {
//               //             // Navigator.pop(context); //
//               //             //widget.onBackToBiometric;
//               //           },
//               //           icon: const Icon(Icons.arrow_back_rounded),
//               //           style: IconButton.styleFrom(
//               //             backgroundColor: Colors.white,
//               //             shape: RoundedRectangleBorder(
//               //               borderRadius: BorderRadius.circular(12),
//               //             ),
//               //           ),
//               //         ),
//               //       ],
//               //     ),
//               //   ),
//
//               Expanded(
//                 child: SingleChildScrollView(
//                   child: Padding(
//                     padding: const EdgeInsets.all(24),
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         // Header Icon
//                         AnimatedBuilder(
//                           animation: _shakeController,
//                           builder: (context, child) {
//                             return Transform.translate(
//                               offset: Offset(
//                                 _shakeController.value *
//                                     (showError ? 10 : 0) *
//                                     (_shakeController.value < 0.5 ? 1 : -1),
//                                 0,
//                               ),
//                               child: child,
//                             );
//                           },
//                           child: Container(
//                             padding: const EdgeInsets.all(24),
//                             decoration: BoxDecoration(
//                               shape: BoxShape.circle,
//                               color: showError
//                                   ? Colors.red.shade100
//                                   : Colors.white60,
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: Colors.blue.withOpacity(0.2),
//                                   blurRadius: 20,
//                                   spreadRadius: 2,
//                                 ),
//                               ],
//                             ),
//                             child: Icon(
//                               isConfirming
//                                   ? Icons.lock_reset_rounded
//                                   : showError
//                                   ? Icons.error_outline_rounded
//                                   : Icons.lock_outline_rounded,
//                               size: 64,
//                               color: showError ? Colors.red : Colors.blue,
//                             ),
//                           ),
//                         ),
//
//                         const SizedBox(height: 32),
//
//                         // Title
//                         Text(
//                           widget.isSetupMode
//                               ? (isConfirming
//                               ? 'Confirm Passcode'
//                               : 'Set Up Passcode')
//                               : 'Enter Passcode',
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
//                           widget.isSetupMode
//                               ? (isConfirming
//                               ? 'Re-enter your 4-digit passcode'
//                               : 'Create a 4-digit passcode for security')
//                               : 'Enter your 4-digit passcode to continue',
//                           textAlign: TextAlign.center,
//                           style: TextStyle(
//                             fontSize: 16,
//                             color: Colors.grey.shade600,
//                             height: 1.5,
//                           ),
//                         ),
//
//                         // Error Message
//                         if (showError) ...[
//                           const SizedBox(height: 16),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 16,
//                               vertical: 12,
//                             ),
//                             decoration: BoxDecoration(
//                               color: Colors.red.shade50,
//                               borderRadius: BorderRadius.circular(12),
//                               border: Border.all(color: Colors.red.shade100),
//                             ),
//                             child: Row(
//                               mainAxisAlignment: MainAxisAlignment.center,
//                               children: [
//                                 Icon(
//                                   Icons.error_outline_rounded,
//                                   color: Colors.red,
//                                   size: 20,
//                                 ),
//                                 const SizedBox(width: 8),
//                                 Flexible(
//                                   child: Text(
//                                     errorMessage,
//                                     textAlign: TextAlign.center,
//                                     style: TextStyle(
//                                       color: Colors.red.shade700,
//                                     ),
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//
//                         const SizedBox(height: 32),
//
//                         // Passcode Dots
//                         Container(
//                           margin: const EdgeInsets.symmetric(horizontal: 40),
//                           child: Row(
//                             mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                             children: List.generate(4, (index) {
//                               final currentPasscode = isConfirming
//                                   ? confirmPasscode
//                                   : enteredPasscode;
//                               final hasDigit = index < currentPasscode.length;
//
//                               return AnimatedContainer(
//                                 duration: const Duration(milliseconds: 200),
//                                 width: 40,
//                                 height: 40,
//                                 decoration: BoxDecoration(
//                                   shape: BoxShape.circle,
//                                   color: hasDigit
//                                       ? obscurePasscode
//                                       ? Colors.deepPurple
//                                       : Colors.transparent
//                                       : Colors.grey.shade300,
//                                   border: obscurePasscode
//                                       ? null
//                                       : Border.all(
//                                     color: hasDigit
//                                         ? Colors.deepPurple
//                                         : Colors.grey.shade300,
//                                     width: 2,
//                                   ),
//                                 ),
//                                 child: obscurePasscode
//                                     ? null
//                                     : hasDigit
//                                     ? Center(
//                                   child: Text(
//                                     currentPasscode[index],
//                                     style: const TextStyle(
//                                       fontSize: 14,
//                                       fontWeight: FontWeight.bold,
//                                       color: Colors.deepPurple,
//                                     ),
//                                   ),
//                                 )
//                                     : null,
//                               );
//                             }),
//                           ),
//                         ),
//
//                         // Toggle Visibility
//                         if (!widget.isSetupMode) ...[
//                           const SizedBox(height: 16),
//                           TextButton.icon(
//                             onPressed: _toggleObscurePasscode,
//                             icon: Icon(
//                               obscurePasscode
//                                   ? Icons.visibility_off_outlined
//                                   : Icons.visibility_outlined,
//                               size: 18,
//                             ),
//                             label: Text(
//                               obscurePasscode ? 'Show numbers' : 'Hide numbers',
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 color: Colors.grey.shade600,
//                               ),
//                             ),
//                           ),
//                         ],
//
//                         // Attempts Counter
//                         if (!widget.isSetupMode && remainingAttempts < 5) ...[
//                           const SizedBox(height: 8),
//                           Text(
//                             'Attempts remaining: $remainingAttempts',
//                             style: TextStyle(
//                               fontSize: 14,
//                               color: Colors.grey.shade600,
//                             ),
//                           ),
//                         ],
//
//                         //  const SizedBox(height: 48),
//
//                         // Number Pad
//                         GridView.count(
//                           shrinkWrap: true,
//                           physics: const NeverScrollableScrollPhysics(),
//                           crossAxisCount: 3,
//                           mainAxisSpacing: 12,
//                           crossAxisSpacing: 18,
//                           childAspectRatio: 1.7,
//                           children: [
//                             ...List.generate(9, (index) {
//                               final number = (index + 1).toString();
//                               return _NumberButton(
//                                 number: number,
//                                 onPressed: () => _onNumberPressed(number),
//                               );
//                             }),
//                             const SizedBox.shrink(), // Empty space
//                             _NumberButton(
//                               number: '0',
//                               onPressed: () => _onNumberPressed('0'),
//                             ),
//                             _NumberButton(
//                               icon: Icons.backspace_outlined,
//                               onPressed: _onDeletePressed,
//                             ),
//                           ],
//                         ),
//
//                         const SizedBox(height: 24),
//
//                         // Forgot Passcode (only in verification mode)
//                         //if (!widget.isSetupMode ) ...[
//                           if(storedPasscode == null)
//                             TextButton(
//                               onPressed: _registerUser,
//                               child: const Text('Register user'),
//                             ),
//                        // ],
//
//                         // Setup Instructions
//                         if (widget.isSetupMode) ...[
//                           const SizedBox(height: 24),
//                           Container(
//                             padding: const EdgeInsets.all(16),
//                             decoration: BoxDecoration(
//                               color: Colors.grey.shade50,
//                               borderRadius: BorderRadius.circular(12),
//                               border: Border.all(color: Colors.grey.shade200),
//                             ),
//                             child: Row(
//                               children: [
//                                 Icon(
//                                   Icons.info_outline_rounded,
//                                   color: Colors.deepPurple,
//                                 ),
//                                 const SizedBox(width: 12),
//                                 Expanded(
//                                   child: Text(
//                                     'Choose a passcode that is easy to remember '
//                                         'but hard for others to guess.',
//                                     style: TextStyle(
//                                       color: Colors.grey.shade600,
//                                       fontSize: 14,
//                                     ),
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//
//                         const SizedBox(height: 32),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// class _NumberButton extends StatelessWidget {
//   final String? number;
//   final IconData? icon;
//   final VoidCallback onPressed;
//
//   const _NumberButton({this.number, this.icon, required this.onPressed});
//
//   @override
//   Widget build(BuildContext context) {
//     return Material(
//       color: Colors.transparent,
//       child: InkWell(
//         onTap: onPressed,
//         borderRadius: BorderRadius.circular(16),
//         child: Container(
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(16),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.05),
//                 blurRadius: 8,
//                 offset: const Offset(0, 4),
//               ),
//             ],
//           ),
//           child: Center(
//             child: number != null
//                 ? Text(
//               number!,
//               style: TextStyle(
//                 fontSize: 28,
//                 fontWeight: FontWeight.w500,
//                 color: Colors.grey.shade800,
//               ),
//             )
//                 : Icon(icon, size: 28, color: Colors.grey.shade600),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
//
//
// // import 'package:di_cqur/views/user_register_update.dart';
// // import 'package:flutter/material.dart';
// // import 'package:flutter/services.dart';
// //
// // import '../db/db_model/auth_setting_mosel.dart';
// // import '../repository/auth_db_service.dart';
// //
// // class PasscodeScreen extends StatefulWidget {
// //   final VoidCallback onSuccess;
// //   final bool isSetupMode;
// //   final String? storedPasscode;
// //
// //   const PasscodeScreen({
// //     super.key,
// //     required this.onSuccess,
// //     this.isSetupMode = false,
// //     this.storedPasscode,
// //   });
// //
// //   @override
// //   State<PasscodeScreen> createState() => _PasscodeScreenState();
// // }
// //
// // class _PasscodeScreenState extends State<PasscodeScreen>
// //     with SingleTickerProviderStateMixin {
// //   List<String> enteredPasscode = [];
// //   List<String> confirmPasscode = [];
// //
// //   bool isConfirming = false;
// //   bool showError = false;
// //   String errorMessage = '';
// //   late AnimationController _shakeController;
// //   int remainingAttempts = 5;
// //   bool obscurePasscode = true;
// //   String? storedPasscode;
// //
// //   @override
// //   void initState() {
// //     super.initState();
// //     _loadPasscode();
// //     _shakeController = AnimationController(
// //       duration: const Duration(milliseconds: 500),
// //       vsync: this,
// //     );
// //   }
// //
// //   Future<void> _loadPasscode() async {
// //     storedPasscode = await AuthDbService.getStoredPasscode();
// //     if (mounted) setState(() {});
// //   }
// //
// //   @override
// //   void dispose() {
// //     _shakeController.dispose();
// //     super.dispose();
// //   }
// //
// //   // Logic remains identical to your original code
// //   void _onNumberPressed(String number) {
// //     HapticFeedback.lightImpact();
// //     setState(() {
// //       if (showError) {
// //         showError = false;
// //         errorMessage = '';
// //       }
// //
// //       if (!isConfirming) {
// //         if (enteredPasscode.length < 4) {
// //           enteredPasscode.add(number);
// //           if (enteredPasscode.length == 4) {
// //             if (widget.isSetupMode) {
// //               _startConfirmation();
// //             } else {
// //               _verifyPasscode();
// //             }
// //           }
// //         }
// //       } else {
// //         if (confirmPasscode.length < 4) {
// //           confirmPasscode.add(number);
// //           if (confirmPasscode.length == 4) {
// //             _confirmPasscode();
// //           }
// //         }
// //       }
// //     });
// //   }
// //
// //   Future<void> _registerUser() async {
// //     final bool? success = await Navigator.push(
// //       context,
// //       MaterialPageRoute(builder: (_) => const UserFormPage()),
// //     );
// //     if (success == true) {
// //       _loadPasscode();
// //     }
// //   }
// //
// //   void _onDeletePressed() {
// //     HapticFeedback.lightImpact();
// //     setState(() {
// //       if (showError) {
// //         showError = false;
// //         errorMessage = '';
// //       }
// //       if (!isConfirming) {
// //         if (enteredPasscode.isNotEmpty) enteredPasscode.removeLast();
// //       } else {
// //         if (confirmPasscode.isNotEmpty) confirmPasscode.removeLast();
// //       }
// //     });
// //   }
// //
// //   void _startConfirmation() {
// //     Future.delayed(const Duration(milliseconds: 300), () {
// //       if (mounted) setState(() => isConfirming = true);
// //     });
// //   }
// //
// //   void _verifyPasscode() {
// //     final enteredCode = enteredPasscode.join();
// //     if (widget.storedPasscode == enteredCode || storedPasscode == enteredCode) {
// //       _onSuccess();
// //     } else {
// //       _onError('Incorrect passcode. Try again.');
// //       remainingAttempts--;
// //       if (remainingAttempts <= 0) _lockOut();
// //     }
// //   }
// //
// //   void _confirmPasscode() {
// //     final firstCode = enteredPasscode.join();
// //     final secondCode = confirmPasscode.join();
// //     if (firstCode == secondCode) {
// //       _onSuccess();
// //     } else {
// //       _onError('Passcodes do not match. Try again.');
// //       _resetPasscode();
// //     }
// //   }
// //
// //   void _onSuccess() {
// //     HapticFeedback.heavyImpact();
// //     widget.onSuccess();
// //   }
// //
// //   void _onError(String message) {
// //     HapticFeedback.heavyImpact();
// //     setState(() {
// //       showError = true;
// //       errorMessage = message;
// //     });
// //     _shakeController.forward(from: 0);
// //   }
// //
// //   void _resetPasscode() {
// //     setState(() {
// //       enteredPasscode.clear();
// //       confirmPasscode.clear();
// //       isConfirming = false;
// //     });
// //   }
// //
// //   void _lockOut() {
// //     setState(() {
// //       errorMessage = 'Too many attempts. Try again in 30 minutes.';
// //       showError = true;
// //     });
// //   }
// //
// //   void _toggleObscurePasscode() {
// //     setState(() => obscurePasscode = !obscurePasscode);
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     final theme = Theme.of(context);
// //     final colorScheme = theme.colorScheme;
// //
// //     return Scaffold(
// //       body: Container(
// //         decoration: BoxDecoration(
// //           gradient: LinearGradient(
// //             begin: Alignment.topCenter,
// //             end: Alignment.bottomCenter,
// //             colors: [
// //               colorScheme.primaryContainer.withOpacity(0.3),
// //               colorScheme.surface,
// //             ],
// //           ),
// //         ),
// //         child: SafeArea(
// //           child: Column(
// //             children: [
// //               if (widget.storedPasscode != null)
// //                 Padding(
// //                   padding: const EdgeInsets.all(16),
// //                   child: Row(
// //                     children: [
// //                       IconButton(
// //                         onPressed: () => Navigator.pop(context),
// //                         icon: const Icon(Icons.arrow_back_rounded),
// //                         style: IconButton.styleFrom(
// //                           backgroundColor: colorScheme.surface,
// //                           foregroundColor: colorScheme.onSurface,
// //                           shape: RoundedRectangleBorder(
// //                             borderRadius: BorderRadius.circular(12),
// //                           ),
// //                         ),
// //                       ),
// //                     ],
// //                   ),
// //                 ),
// //               Expanded(
// //                 child: SingleChildScrollView(
// //                   child: Padding(
// //                     padding: const EdgeInsets.all(24),
// //                     child: Column(
// //                       mainAxisAlignment: MainAxisAlignment.center,
// //                       children: [
// //                         // Header Icon
// //                         AnimatedBuilder(
// //                           animation: _shakeController,
// //                           builder: (context, child) {
// //                             return Transform.translate(
// //                               offset: Offset(
// //                                 _shakeController.value * (showError ? 10 : 0) * (_shakeController.value < 0.5 ? 1 : -1),
// //                                 0,
// //                               ),
// //                               child: child,
// //                             );
// //                           },
// //                           child: Container(
// //                             padding: const EdgeInsets.all(24),
// //                             decoration: BoxDecoration(
// //                               shape: BoxShape.circle,
// //                               color: showError
// //                                   ? colorScheme.errorContainer
// //                                   : colorScheme.surfaceVariant.withOpacity(0.6),
// //                               boxShadow: [
// //                                 BoxShadow(
// //                                   color: colorScheme.primary.withOpacity(0.1),
// //                                   blurRadius: 20,
// //                                   spreadRadius: 2,
// //                                 ),
// //                               ],
// //                             ),
// //                             child: Icon(
// //                               isConfirming
// //                                   ? Icons.lock_reset_rounded
// //                                   : showError
// //                                   ? Icons.error_outline_rounded
// //                                   : Icons.lock_outline_rounded,
// //                               size: 64,
// //                               color: showError ? colorScheme.error : colorScheme.primary,
// //                             ),
// //                           ),
// //                         ),
// //                         const SizedBox(height: 32),
// //                         Text(
// //                           widget.isSetupMode
// //                               ? (isConfirming ? 'Confirm Passcode' : 'Set Up Passcode')
// //                               : 'Enter Passcode',
// //                           style: theme.textTheme.headlineMedium?.copyWith(
// //                             fontWeight: FontWeight.w700,
// //                             color: colorScheme.onSurface,
// //                           ),
// //                         ),
// //                         const SizedBox(height: 12),
// //                         Text(
// //                           widget.isSetupMode
// //                               ? (isConfirming ? 'Re-enter your 4-digit passcode' : 'Create a 4-digit passcode for security')
// //                               : 'Enter your 4-digit passcode to continue',
// //                           textAlign: TextAlign.center,
// //                           style: theme.textTheme.bodyMedium?.copyWith(
// //                             color: colorScheme.onSurfaceVariant,
// //                           ),
// //                         ),
// //                         if (showError) ...[
// //                           const SizedBox(height: 16),
// //                           Container(
// //                             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
// //                             decoration: BoxDecoration(
// //                               color: colorScheme.errorContainer,
// //                               borderRadius: BorderRadius.circular(12),
// //                               border: Border.all(color: colorScheme.error.withOpacity(0.2)),
// //                             ),
// //                             child: Row(
// //                               mainAxisAlignment: MainAxisAlignment.center,
// //                               children: [
// //                                 Icon(Icons.error_outline_rounded, color: colorScheme.error, size: 20),
// //                                 const SizedBox(width: 8),
// //                                 Flexible(
// //                                   child: Text(
// //                                     errorMessage,
// //                                     textAlign: TextAlign.center,
// //                                     style: TextStyle(color: colorScheme.onErrorContainer),
// //                                   ),
// //                                 ),
// //                               ],
// //                             ),
// //                           ),
// //                         ],
// //                         const SizedBox(height: 32),
// //                         // Passcode Dots
// //                         Container(
// //                           margin: const EdgeInsets.symmetric(horizontal: 40),
// //                           child: Row(
// //                             mainAxisAlignment: MainAxisAlignment.spaceEvenly,
// //                             children: List.generate(4, (index) {
// //                               final currentPasscode = isConfirming ? confirmPasscode : enteredPasscode;
// //                               final hasDigit = index < currentPasscode.length;
// //                               return AnimatedContainer(
// //                                 duration: const Duration(milliseconds: 200),
// //                                 width: 40,
// //                                 height: 40,
// //                                 decoration: BoxDecoration(
// //                                   shape: BoxShape.circle,
// //                                   color: hasDigit
// //                                       ? (obscurePasscode ? colorScheme.primary : Colors.transparent)
// //                                       : colorScheme.outlineVariant,
// //                                   border: (!obscurePasscode && hasDigit)
// //                                       ? Border.all(color: colorScheme.primary, width: 2)
// //                                       : null,
// //                                 ),
// //                                 child: (!obscurePasscode && hasDigit)
// //                                     ? Center(
// //                                   child: Text(
// //                                     currentPasscode[index],
// //                                     style: TextStyle(
// //                                       fontSize: 16,
// //                                       fontWeight: FontWeight.bold,
// //                                       color: colorScheme.primary,
// //                                     ),
// //                                   ),
// //                                 )
// //                                     : null,
// //                               );
// //                             }),
// //                           ),
// //                         ),
// //                         if (!widget.isSetupMode) ...[
// //                           const SizedBox(height: 16),
// //                           TextButton.icon(
// //                             onPressed: _toggleObscurePasscode,
// //                             icon: Icon(obscurePasscode ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
// //                             label: Text(obscurePasscode ? 'Show numbers' : 'Hide numbers'),
// //                           ),
// //                         ],
// //                         if (!widget.isSetupMode && remainingAttempts < 5) ...[
// //                           const SizedBox(height: 8),
// //                           Text('Attempts remaining: $remainingAttempts',
// //                               style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.secondary)),
// //                         ],
// //                         const SizedBox(height: 32),
// //                         // Number Pad
// //                         GridView.count(
// //                           shrinkWrap: true,
// //                           physics: const NeverScrollableScrollPhysics(),
// //                           crossAxisCount: 3,
// //                           mainAxisSpacing: 12,
// //                           crossAxisSpacing: 18,
// //                           childAspectRatio: 1.7,
// //                           children: [
// //                             ...List.generate(9, (index) {
// //                               final number = (index + 1).toString();
// //                               return _NumberButton(number: number, onPressed: () => _onNumberPressed(number));
// //                             }),
// //                             const SizedBox.shrink(),
// //                             _NumberButton(number: '0', onPressed: () => _onNumberPressed('0')),
// //                             _NumberButton(icon: Icons.backspace_outlined, onPressed: _onDeletePressed),
// //                           ],
// //                         ),
// //                         const SizedBox(height: 24),
// //                         if (!widget.isSetupMode && storedPasscode == null)
// //                           TextButton(onPressed: _registerUser, child: const Text('Register user')),
// //                         if (widget.isSetupMode) ...[
// //                           const SizedBox(height: 24),
// //                           Container(
// //                             padding: const EdgeInsets.all(16),
// //                             decoration: BoxDecoration(
// //                               color: colorScheme.surfaceVariant.withOpacity(0.3),
// //                               borderRadius: BorderRadius.circular(12),
// //                               border: Border.all(color: colorScheme.outlineVariant),
// //                             ),
// //                             child: Row(
// //                               children: [
// //                                 Icon(Icons.info_outline_rounded, color: colorScheme.primary),
// //                                 const SizedBox(width: 12),
// //                                 Expanded(
// //                                   child: Text(
// //                                     'Choose a passcode that is easy to remember but hard for others to guess.',
// //                                     style: theme.textTheme.bodySmall,
// //                                   ),
// //                                 ),
// //                               ],
// //                             ),
// //                           ),
// //                         ],
// //                         const SizedBox(height: 32),
// //                       ],
// //                     ),
// //                   ),
// //                 ),
// //               ),
// //             ],
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// // }
// //
// // class _NumberButton extends StatelessWidget {
// //   final String? number;
// //   final IconData? icon;
// //   final VoidCallback onPressed;
// //
// //   const _NumberButton({this.number, this.icon, required this.onPressed});
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     final colorScheme = Theme.of(context).colorScheme;
// //     return Material(
// //       color: Colors.transparent,
// //       child: InkWell(
// //         onTap: onPressed,
// //         borderRadius: BorderRadius.circular(16),
// //         child: Container(
// //           decoration: BoxDecoration(
// //             color: colorScheme.surface,
// //             borderRadius: BorderRadius.circular(16),
// //             boxShadow: [
// //               BoxShadow(
// //                 color: Colors.black.withOpacity(0.05),
// //                 blurRadius: 8,
// //                 offset: const Offset(0, 4),
// //               ),
// //             ],
// //           ),
// //           child: Center(
// //             child: number != null
// //                 ? Text(
// //               number!,
// //               style: TextStyle(
// //                 fontSize: 28,
// //                 fontWeight: FontWeight.w500,
// //                 color: colorScheme.onSurface,
// //               ),
// //             )
// //                 : Icon(icon, size: 28, color: colorScheme.onSurfaceVariant),
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// // }
// //
// //
// // // import 'package:di_cqur/views/user_register_update.dart';
// // // import 'package:flutter/material.dart';
// // // import 'package:flutter/services.dart';
// // //
// // // import '../db/db_model/auth_setting_mosel.dart';
// // // import '../repository/auth_db_service.dart';
// // //
// // // class PasscodeScreen extends StatefulWidget {
// // //   final VoidCallback onSuccess;
// // //   //final VoidCallback onBackToBiometric;
// // //   final bool isSetupMode; // For setting up new passcode
// // //   final String? storedPasscode; // For verification mode
// // //
// // //   const PasscodeScreen({
// // //     super.key,
// // //     required this.onSuccess,
// // //     // required this.onBackToBiometric,
// // //     this.isSetupMode = false,
// // //     this.storedPasscode,
// // //   });
// // //
// // //   @override
// // //   State<PasscodeScreen> createState() => _PasscodeScreenState();
// // // }
// // //
// // // class _PasscodeScreenState extends State<PasscodeScreen>
// // //     with SingleTickerProviderStateMixin {
// // //   List<String> enteredPasscode = [];
// // //   List<String> confirmPasscode = [];
// // //
// // //   bool isConfirming = false;
// // //   bool showError = false;
// // //   String errorMessage = '';
// // //   late AnimationController _shakeController;
// // //   int remainingAttempts = 5;
// // //   bool obscurePasscode = true;
// // //   String? storedPasscode;
// // //
// // //   @override
// // //   void initState() {
// // //     super.initState();
// // //     _loadPasscode();
// // //     _shakeController = AnimationController(
// // //       duration: const Duration(milliseconds: 500),
// // //       vsync: this,
// // //     );
// // //   }
// // //   Future<void> _loadPasscode() async {
// // //     storedPasscode = await AuthDbService.getStoredPasscode();
// // //     setState(() {});
// // //   }
// // //   @override
// // //   void dispose() {
// // //     _shakeController.dispose();
// // //     super.dispose();
// // //   }
// // //
// // //   void _onNumberPressed(String number) {
// // //     HapticFeedback.lightImpact();
// // //     setState(() {
// // //       if (showError) {
// // //         showError = false;
// // //         errorMessage = '';
// // //       }
// // //
// // //       if (!isConfirming) {
// // //         if (enteredPasscode.length < 4) {
// // //           enteredPasscode.add(number);
// // //           if (enteredPasscode.length == 4) {
// // //             if (widget.isSetupMode) {
// // //               _startConfirmation();
// // //             } else {
// // //               _verifyPasscode();
// // //             }
// // //           }
// // //         }
// // //       } else {
// // //         if (confirmPasscode.length < 4) {
// // //           confirmPasscode.add(number);
// // //           if (confirmPasscode.length == 4) {
// // //             _confirmPasscode();
// // //           }
// // //         }
// // //       }
// // //     });
// // //   }
// // //   Future<void> _registerUser() async {
// // //     final bool success = await Navigator.push(
// // //       context,
// // //       MaterialPageRoute(builder: (_) => const UserFormPage()),
// // //     );
// // //     if(success){
// // //       _loadPasscode();
// // //     }
// // //
// // //   }
// // //
// // //
// // //   void _onDeletePressed() {
// // //     HapticFeedback.lightImpact();
// // //     setState(() {
// // //       if (showError) {
// // //         showError = false;
// // //         errorMessage = '';
// // //       }
// // //
// // //       if (!isConfirming) {
// // //         if (enteredPasscode.isNotEmpty) {
// // //           enteredPasscode.removeLast();
// // //         }
// // //       } else {
// // //         if (confirmPasscode.isNotEmpty) {
// // //           confirmPasscode.removeLast();
// // //         }
// // //       }
// // //     });
// // //   }
// // //
// // //   void _startConfirmation() {
// // //     Future.delayed(const Duration(milliseconds: 300), () {
// // //       setState(() {
// // //         isConfirming = true;
// // //       });
// // //     });
// // //   }
// // //
// // //   void _verifyPasscode() {
// // //     final enteredCode = enteredPasscode.join();
// // //     print("saved passcode ${storedPasscode}");
// // //     if (widget.storedPasscode == enteredCode || storedPasscode ==enteredCode) {
// // //       _onSuccess();
// // //     } else {
// // //       _onError('Incorrect passcode. Try again.');
// // //       remainingAttempts--;
// // //       if (remainingAttempts <= 0) {
// // //         _lockOut();
// // //       }
// // //     }
// // //   }
// // //
// // //   void _confirmPasscode() {
// // //     final firstCode = enteredPasscode.join();
// // //     final secondCode = confirmPasscode.join();
// // //
// // //     if (firstCode == secondCode) {
// // //       // Save passcode here (use secure storage like flutter_secure_storage)
// // //       _savePasscode(firstCode);
// // //       _onSuccess();
// // //     } else {
// // //       _onError('Passcodes do not match. Try again.');
// // //       _resetPasscode();
// // //     }
// // //   }
// // //
// // //   Future<void> _savePasscode(String passcode) async {
// // //     // Implement secure storage
// // //     // await FlutterSecureStorage().write(key: 'app_passcode', value: passcode);
// // //   }
// // //
// // //   void _onSuccess() {
// // //     HapticFeedback.heavyImpact();
// // //     widget.onSuccess();
// // //   }
// // //
// // //   void _onError(String message) {
// // //     HapticFeedback.heavyImpact();
// // //     setState(() {
// // //       showError = true;
// // //       errorMessage = message;
// // //     });
// // //     _shakeController.forward(from: 0);
// // //   }
// // //
// // //   void _resetPasscode() {
// // //     setState(() {
// // //       enteredPasscode.clear();
// // //       confirmPasscode.clear();
// // //       isConfirming = false;
// // //     });
// // //   }
// // //
// // //   void _lockOut() {
// // //     setState(() {
// // //       errorMessage = 'Too many attempts. Try again in 30 minutes.';
// // //       showError = true;
// // //     });
// // //     // Implement lockout logic
// // //   }
// // //
// // //   void _toggleObscurePasscode() {
// // //     setState(() {
// // //       obscurePasscode = !obscurePasscode;
// // //     });
// // //   }
// // //
// // //   void _forgotPasscode() {
// // //     showDialog(
// // //       context: context,
// // //       builder: (context) => AlertDialog(
// // //         title: const Text('Forgot Passcode?'),
// // //         content: const Text(
// // //           'For security reasons, you need to reset your passcode. '
// // //           'This will require additional verification.',
// // //         ),
// // //         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
// // //         actions: [
// // //           TextButton(
// // //             onPressed: () => Navigator.pop(context),
// // //             child: const Text('Cancel'),
// // //           ),
// // //           ElevatedButton(
// // //             onPressed: () {
// // //               Navigator.pop(context);
// // //               // Navigate to reset passcode flow
// // //             },
// // //             child: const Text('Reset'),
// // //           ),
// // //         ],
// // //       ),
// // //     );
// // //   }
// // //
// // //   @override
// // //   Widget build(BuildContext context) {
// // //     return Scaffold(
// // //       body: Container(
// // //         decoration: BoxDecoration(
// // //           gradient: LinearGradient(
// // //             begin: Alignment.topCenter,
// // //             end: Alignment.bottomCenter,
// // //             colors: [Colors.deepPurple.shade50, Colors.blue.shade50],
// // //           ),
// // //         ),
// // //         child: SafeArea(
// // //           child: Column(
// // //             children: [
// // //               // Back Button
// // //               if(widget.storedPasscode != null)
// // //               Padding(
// // //                 padding: const EdgeInsets.all(16),
// // //                 child: Row(
// // //                   children: [
// // //                     IconButton(
// // //                       onPressed: () {
// // //                         Navigator.pop(context); //widget.onBackToBiometric,
// // //                       },
// // //                       icon: const Icon(Icons.arrow_back_rounded),
// // //                       style: IconButton.styleFrom(
// // //                         backgroundColor: Colors.white,
// // //                         shape: RoundedRectangleBorder(
// // //                           borderRadius: BorderRadius.circular(12),
// // //                         ),
// // //                       ),
// // //                     ),
// // //                   ],
// // //                 ),
// // //               ),
// // //
// // //               Expanded(
// // //                 child: SingleChildScrollView(
// // //                   child: Padding(
// // //                     padding: const EdgeInsets.all(24),
// // //                     child: Column(
// // //                       mainAxisAlignment: MainAxisAlignment.center,
// // //                       children: [
// // //                         // Header Icon
// // //                         AnimatedBuilder(
// // //                           animation: _shakeController,
// // //                           builder: (context, child) {
// // //                             return Transform.translate(
// // //                               offset: Offset(
// // //                                 _shakeController.value *
// // //                                     (showError ? 10 : 0) *
// // //                                     (_shakeController.value < 0.5 ? 1 : -1),
// // //                                 0,
// // //                               ),
// // //                               child: child,
// // //                             );
// // //                           },
// // //                           child: Container(
// // //                             padding: const EdgeInsets.all(24),
// // //                             decoration: BoxDecoration(
// // //                               shape: BoxShape.circle,
// // //                               color: showError
// // //                                   ? Colors.red.shade100
// // //                                   : Colors.white60,
// // //                               boxShadow: [
// // //                                 BoxShadow(
// // //                                   color: Colors.blue.withOpacity(0.2),
// // //                                   blurRadius: 20,
// // //                                   spreadRadius: 2,
// // //                                 ),
// // //                               ],
// // //                             ),
// // //                             child: Icon(
// // //                               isConfirming
// // //                                   ? Icons.lock_reset_rounded
// // //                                   : showError
// // //                                   ? Icons.error_outline_rounded
// // //                                   : Icons.lock_outline_rounded,
// // //                               size: 64,
// // //                               color: showError ? Colors.red : Colors.blue,
// // //                             ),
// // //                           ),
// // //                         ),
// // //
// // //                         const SizedBox(height: 32),
// // //
// // //                         // Title
// // //                         Text(
// // //                           widget.isSetupMode
// // //                               ? (isConfirming
// // //                                     ? 'Confirm Passcode'
// // //                                     : 'Set Up Passcode')
// // //                               : 'Enter Passcode',
// // //                           style: TextStyle(
// // //                             fontSize: 28,
// // //                             fontWeight: FontWeight.w700,
// // //                             color: Colors.grey.shade800,
// // //                           ),
// // //                         ),
// // //
// // //                         const SizedBox(height: 12),
// // //
// // //                         // Subtitle
// // //                         Text(
// // //                           widget.isSetupMode
// // //                               ? (isConfirming
// // //                                     ? 'Re-enter your 4-digit passcode'
// // //                                     : 'Create a 4-digit passcode for security')
// // //                               : 'Enter your 4-digit passcode to continue',
// // //                           textAlign: TextAlign.center,
// // //                           style: TextStyle(
// // //                             fontSize: 16,
// // //                             color: Colors.grey.shade600,
// // //                             height: 1.5,
// // //                           ),
// // //                         ),
// // //
// // //                         // Error Message
// // //                         if (showError) ...[
// // //                           const SizedBox(height: 16),
// // //                           Container(
// // //                             padding: const EdgeInsets.symmetric(
// // //                               horizontal: 16,
// // //                               vertical: 12,
// // //                             ),
// // //                             decoration: BoxDecoration(
// // //                               color: Colors.red.shade50,
// // //                               borderRadius: BorderRadius.circular(12),
// // //                               border: Border.all(color: Colors.red.shade100),
// // //                             ),
// // //                             child: Row(
// // //                               mainAxisAlignment: MainAxisAlignment.center,
// // //                               children: [
// // //                                 Icon(
// // //                                   Icons.error_outline_rounded,
// // //                                   color: Colors.red,
// // //                                   size: 20,
// // //                                 ),
// // //                                 const SizedBox(width: 8),
// // //                                 Flexible(
// // //                                   child: Text(
// // //                                     errorMessage,
// // //                                     textAlign: TextAlign.center,
// // //                                     style: TextStyle(
// // //                                       color: Colors.red.shade700,
// // //                                     ),
// // //                                   ),
// // //                                 ),
// // //                               ],
// // //                             ),
// // //                           ),
// // //                         ],
// // //
// // //                         const SizedBox(height: 32),
// // //
// // //                         // Passcode Dots
// // //                         Container(
// // //                           margin: const EdgeInsets.symmetric(horizontal: 40),
// // //                           child: Row(
// // //                             mainAxisAlignment: MainAxisAlignment.spaceEvenly,
// // //                             children: List.generate(4, (index) {
// // //                               final currentPasscode = isConfirming
// // //                                   ? confirmPasscode
// // //                                   : enteredPasscode;
// // //                               final hasDigit = index < currentPasscode.length;
// // //
// // //                               return AnimatedContainer(
// // //                                 duration: const Duration(milliseconds: 200),
// // //                                 width: 40,
// // //                                 height: 40,
// // //                                 decoration: BoxDecoration(
// // //                                   shape: BoxShape.circle,
// // //                                   color: hasDigit
// // //                                       ? obscurePasscode
// // //                                             ? Colors.deepPurple
// // //                                             : Colors.transparent
// // //                                       : Colors.grey.shade300,
// // //                                   border: obscurePasscode
// // //                                       ? null
// // //                                       : Border.all(
// // //                                           color: hasDigit
// // //                                               ? Colors.deepPurple
// // //                                               : Colors.grey.shade300,
// // //                                           width: 2,
// // //                                         ),
// // //                                 ),
// // //                                 child: obscurePasscode
// // //                                     ? null
// // //                                     : hasDigit
// // //                                     ? Center(
// // //                                         child: Text(
// // //                                           currentPasscode[index],
// // //                                           style: const TextStyle(
// // //                                             fontSize: 14,
// // //                                             fontWeight: FontWeight.bold,
// // //                                             color: Colors.deepPurple,
// // //                                           ),
// // //                                         ),
// // //                                       )
// // //                                     : null,
// // //                               );
// // //                             }),
// // //                           ),
// // //                         ),
// // //
// // //                         // Toggle Visibility
// // //                         if (!widget.isSetupMode) ...[
// // //                           const SizedBox(height: 16),
// // //                           TextButton.icon(
// // //                             onPressed: _toggleObscurePasscode,
// // //                             icon: Icon(
// // //                               obscurePasscode
// // //                                   ? Icons.visibility_off_outlined
// // //                                   : Icons.visibility_outlined,
// // //                               size: 18,
// // //                             ),
// // //                             label: Text(
// // //                               obscurePasscode ? 'Show numbers' : 'Hide numbers',
// // //                               style: TextStyle(
// // //                                 fontSize: 14,
// // //                                 color: Colors.grey.shade600,
// // //                               ),
// // //                             ),
// // //                           ),
// // //                         ],
// // //
// // //                         // Attempts Counter
// // //                         if (!widget.isSetupMode && remainingAttempts < 5) ...[
// // //                           const SizedBox(height: 8),
// // //                           Text(
// // //                             'Attempts remaining: $remainingAttempts',
// // //                             style: TextStyle(
// // //                               fontSize: 14,
// // //                               color: Colors.grey.shade600,
// // //                             ),
// // //                           ),
// // //                         ],
// // //
// // //                       //  const SizedBox(height: 48),
// // //
// // //                         // Number Pad
// // //                         GridView.count(
// // //                           shrinkWrap: true,
// // //                           physics: const NeverScrollableScrollPhysics(),
// // //                           crossAxisCount: 3,
// // //                           mainAxisSpacing: 12,
// // //                           crossAxisSpacing: 18,
// // //                           childAspectRatio: 1.7,
// // //                           children: [
// // //                             ...List.generate(9, (index) {
// // //                               final number = (index + 1).toString();
// // //                               return _NumberButton(
// // //                                 number: number,
// // //                                 onPressed: () => _onNumberPressed(number),
// // //                               );
// // //                             }),
// // //                             const SizedBox.shrink(), // Empty space
// // //                             _NumberButton(
// // //                               number: '0',
// // //                               onPressed: () => _onNumberPressed('0'),
// // //                             ),
// // //                             _NumberButton(
// // //                               icon: Icons.backspace_outlined,
// // //                               onPressed: _onDeletePressed,
// // //                             ),
// // //                           ],
// // //                         ),
// // //
// // //                         const SizedBox(height: 24),
// // //
// // //                         // Forgot Passcode (only in verification mode)
// // //                         if (!widget.isSetupMode ) ...[
// // //                           if(storedPasscode == null)
// // //                           TextButton(
// // //                             onPressed: _registerUser,
// // //                             child: const Text('Register user'),
// // //                           ),
// // //                         ],
// // //
// // //                         // Setup Instructions
// // //                         if (widget.isSetupMode) ...[
// // //                           const SizedBox(height: 24),
// // //                           Container(
// // //                             padding: const EdgeInsets.all(16),
// // //                             decoration: BoxDecoration(
// // //                               color: Colors.grey.shade50,
// // //                               borderRadius: BorderRadius.circular(12),
// // //                               border: Border.all(color: Colors.grey.shade200),
// // //                             ),
// // //                             child: Row(
// // //                               children: [
// // //                                 Icon(
// // //                                   Icons.info_outline_rounded,
// // //                                   color: Colors.deepPurple,
// // //                                 ),
// // //                                 const SizedBox(width: 12),
// // //                                 Expanded(
// // //                                   child: Text(
// // //                                     'Choose a passcode that is easy to remember '
// // //                                     'but hard for others to guess.',
// // //                                     style: TextStyle(
// // //                                       color: Colors.grey.shade600,
// // //                                       fontSize: 14,
// // //                                     ),
// // //                                   ),
// // //                                 ),
// // //                               ],
// // //                             ),
// // //                           ),
// // //                         ],
// // //
// // //                         const SizedBox(height: 32),
// // //                       ],
// // //                     ),
// // //                   ),
// // //                 ),
// // //               ),
// // //             ],
// // //           ),
// // //         ),
// // //       ),
// // //     );
// // //   }
// // // }
// // //
// // // class _NumberButton extends StatelessWidget {
// // //   final String? number;
// // //   final IconData? icon;
// // //   final VoidCallback onPressed;
// // //
// // //   const _NumberButton({this.number, this.icon, required this.onPressed});
// // //
// // //   @override
// // //   Widget build(BuildContext context) {
// // //     return Material(
// // //       color: Colors.transparent,
// // //       child: InkWell(
// // //         onTap: onPressed,
// // //         borderRadius: BorderRadius.circular(16),
// // //         child: Container(
// // //           decoration: BoxDecoration(
// // //             color: Colors.white,
// // //             borderRadius: BorderRadius.circular(16),
// // //             boxShadow: [
// // //               BoxShadow(
// // //                 color: Colors.black.withOpacity(0.05),
// // //                 blurRadius: 8,
// // //                 offset: const Offset(0, 4),
// // //               ),
// // //             ],
// // //           ),
// // //           child: Center(
// // //             child: number != null
// // //                 ? Text(
// // //                     number!,
// // //                     style: TextStyle(
// // //                       fontSize: 28,
// // //                       fontWeight: FontWeight.w500,
// // //                       color: Colors.grey.shade800,
// // //                     ),
// // //                   )
// // //                 : Icon(icon, size: 28, color: Colors.grey.shade600),
// // //           ),
// // //         ),
// // //       ),
// // //     );
// // //   }
// // // }
