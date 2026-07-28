import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/settings/widget/appbar_with_subtitle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../cubits/controls/controls_cubit.dart';
import '../../repository/site_repo.dart';
import '../../shared_preference/passcode_prefs.dart';

class ChangePasscodePage extends StatefulWidget {
  final String siteName;
  final String panelPin;
  final String simNumber;

  const ChangePasscodePage({
    required this.panelPin,
    required this.simNumber,
    required this.siteName,
    super.key,
  });

  @override
  State<ChangePasscodePage> createState() => _ChangePasscodePageState();
}

class _ChangePasscodePageState extends State<ChangePasscodePage> {
  final List<TextEditingController> _currentControllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  final List<TextEditingController> _newControllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  final List<TextEditingController> _confirmControllers = List.generate(
    4,
    (_) => TextEditingController(),
  );

  final List<FocusNode> _currentFocusNodes = List.generate(
    4,
    (_) => FocusNode(),
  );
  final List<FocusNode> _newFocusNodes = List.generate(4, (_) => FocusNode());
  final List<FocusNode> _confirmFocusNodes = List.generate(
    4,
    (_) => FocusNode(),
  );
  final SiteRepository repository = SiteRepository();
  bool _isCurrentVisible = false;
  bool _isNewVisible = false;
  bool _isConfirmVisible = false;

  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _setupListeners();
  }

  void _setupListeners() {
    // Auto-advance to next field for current passcode
    for (int i = 0; i < 4; i++) {
      _currentControllers[i].addListener(() {
        if (_currentControllers[i].text.length == 1 && i < 3) {
          _currentFocusNodes[i + 1].requestFocus();
        }
      });
    }

    // Auto-advance to next field for new passcode
    for (int i = 0; i < 4; i++) {
      _newControllers[i].addListener(() {
        if (_newControllers[i].text.length == 1 && i < 3) {
          _newFocusNodes[i + 1].requestFocus();
        }
      });
    }

    // Auto-advance to next field for confirm passcode
    for (int i = 0; i < 4; i++) {
      _confirmControllers[i].addListener(() {
        if (_confirmControllers[i].text.length == 1 && i < 3) {
          _confirmFocusNodes[i + 1].requestFocus();
        }
      });
    }
  }

  String _getCurrentPasscode() {
    return _currentControllers.map((c) => c.text).join();
  }

  String _getNewPasscode() {
    return _newControllers.map((c) => c.text).join();
  }

  String _getConfirmPasscode() {
    return _confirmControllers.map((c) => c.text).join();
  }

  bool _areAllCurrentFieldsFilled() {
    return _currentControllers.every((c) => c.text.length == 1);
  }

  bool _areAllNewFieldsFilled() {
    return _newControllers.every((c) => c.text.length == 1);
  }

  bool _areAllConfirmFieldsFilled() {
    return _confirmControllers.every((c) => c.text.length == 1);
  }

  // Main save function for changing 4-digit passcode
  Future<void> _changePasscode() async {
    final cubit = context.read<ControlCubit>();

    // Validate all fields are filled
    if (!_areAllCurrentFieldsFilled()) {
      _showMessage('Please enter complete current passcode', isError: true);
      return;
    }

    if (!_areAllNewFieldsFilled()) {
      _showMessage('Please enter complete new passcode', isError: true);
      return;
    }

    if (!_areAllConfirmFieldsFilled()) {
      _showMessage('Please confirm complete new passcode', isError: true);
      return;
    }

    final currentPasscode = _getCurrentPasscode();
    final newPasscode = _getNewPasscode();
    final confirmPasscode = _getConfirmPasscode();

    // Check if new passcode matches confirmation
    if (newPasscode != confirmPasscode) {
      _showMessage('New passcodes do not match', isError: true);
      return;
    }

    // Check if current and new passcode are same
    if (currentPasscode == newPasscode) {
      _showMessage(
        'New passcode must be different from current',
        isError: true,
      );
      return;
    }

    // Validate 4-digit format
    if (!RegExp(r'^\d{4}$').hasMatch(newPasscode)) {
      _showMessage('Passcode must be exactly 4 digits', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    try {
      // First verify current passcode
      final isVerified = await _verifyCurrentPasscode(currentPasscode);

      if (!isVerified) {
        _showMessage('Current passcode is incorrect', isError: true);
        setState(() => _isSaving = false);
        return;
      }

     await cubit.changePasscode(widget.simNumber, newPasscode);
      //await _saveToLocalStorage(newPasscode);
      await SiteRepository().updatePanelPinBySim(widget.simNumber, newPasscode);
      await PasscodeService().savePasscode(widget.simNumber, newPasscode);
      _showMessage(
        'Passcode changed command send successfully!',
        isError: false,
      );
      //_showMessage('Passcode changed successfully!', isError: false);

      // Clear all fields
      for (var c in _currentControllers) {
        c.clear();
      }
      for (var c in _newControllers) {
        c.clear();
      }
      for (var c in _confirmControllers) {
        c.clear();
      }

      // Return success to previous page
      Navigator.pop(context, true);
      // } else {
      //   _showMessage('Failed to change passcode. Please try again.', isError: true);
      // }
    } catch (e) {
      debugPrint('Change passcode error: $e');
      _showMessage('Network error. Please try again.', isError: true);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  // Verify current passcode
  // Verify current passcode (single source of truth)
  Future<bool> _verifyCurrentPasscode(String passcode) async {
    try {
      final site = await repository.getByPhone(widget.simNumber);
      final savedPasscode = site?.panelPin;
      // final prefs = await SharedPreferences.getInstance();
      //
      // final key = 'passcode_${widget.simNumber}';
      //final savedPasscode = prefs.getString(key);

      // debugPrint('---- VERIFY DEBUG ----');
      // debugPrint('SIM Number: ${widget.simNumber}');
      // debugPrint('Storage Key: $key');
      // debugPrint('Entered Passcode: $passcode');
      // debugPrint('Saved Passcode: $savedPasscode');
      // debugPrint('Default Panel Pin: ${widget.panelPin}');
      // debugPrint('----------------------');

      // First time app run (nothing saved yet)
      if (savedPasscode == null) {
        final isMatch = passcode == widget.panelPin;
        debugPrint('No saved passcode. Comparing with default.');
        debugPrint('Match with default? $isMatch');
        return isMatch;
      }

      final isMatch = savedPasscode == passcode;
      debugPrint('Match with saved passcode? $isMatch');

      return isMatch;
    } catch (e) {
      debugPrint('Verification error: $e');
      return false;
    }
  }

  // Save to local storage
  // Save new passcode locally
  // Future<void> _saveToLocalStorage(String newPasscode) async {
  //   final prefs = await SharedPreferences.getInstance();
  //
  //   // Always use simNumber as key
  //   await prefs.setString('passcode_${widget.simNumber}', newPasscode);
  // }

  // Show message helper
  void _showMessage(String message, {required bool isError}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _buildPasscodeInputRow({
    required List<TextEditingController> controllers,
    required List<FocusNode> focusNodes,
    required bool isVisible,
    required String label,
    required IconData icon,
    required Color iconColor,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark
                    ? iconColor.commonOpacity(0.2)
                    : iconColor.commonOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            8.horizontalSpace,
            Text(
              label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            IconButton(
              icon: Icon(
                isVisible ? Icons.visibility_off : Icons.visibility,
                size: 20,
                color: Colors.grey,
              ),
              onPressed: () {
                setState(() {
                  if (label.contains('Current')) {
                    _isCurrentVisible = !_isCurrentVisible;
                  } else if (label.contains('New')) {
                    _isNewVisible = !_isNewVisible;
                  } else {
                    _isConfirmVisible = !_isConfirmVisible;
                  }
                });
              },
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        // const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(4, (index) {
            return Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2C2C2C) : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: controllers[index].text.isNotEmpty
                      ? iconColor
                      : isDark
                      ? Colors.grey.shade700
                      : Colors.grey.shade300,
                  width: controllers[index].text.isNotEmpty ? 2 : 1,
                ),
              ),
              child: Center(
                child: KeyboardListener(
                  focusNode: FocusNode(),
                  onKeyEvent: (event) {
                    if (event.logicalKey == LogicalKeyboardKey.backspace &&
                        controllers[index].text.isEmpty &&
                        index > 0) {
                      FocusScope.of(context).requestFocus(focusNodes[index - 1]);
                    }
                  },
                  child: TextField(
                    controller: controllers[index],
                    focusNode: focusNodes[index],
                  obscureText: !isVisible,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 1,
                  cursorRadius: Radius.circular(20),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),

                  decoration: InputDecoration(
                    counterText: '',
                    border: OutlineInputBorder(
                      borderSide: BorderSide(width: 0),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: isDark
                            ? iconColor.commonOpacity(0.2)
                            : iconColor.commonOpacity(0.1),
                      ),
                    ),
                  ),
                  onChanged: (value) {
                    if (value.length == 1 && index < 3) {
                      focusNodes[index + 1].requestFocus();
                    }
                    setState(() {});
                  },
                ),
              ),
            ));
          }),
        ),
      ],
    );
  }

  @override
  void dispose() {
    for (var c in _currentControllers) {
      c.dispose();
    }
    for (var c in _newControllers) {
      c.dispose();
    }
    for (var c in _confirmControllers) {
      c.dispose();
    }
    for (var f in _currentFocusNodes) {
      f.dispose();
    }
    for (var f in _newFocusNodes) {
      f.dispose();
    }
    for (var f in _confirmFocusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: "Change Passcode",
          subtitle: widget.siteName,
        ),
        // const Text(
        //   "Change Passcode",
        //   style: TextStyle(fontWeight: FontWeight.w600),
        // ),
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [const Color(0xFF1E1E1E), const Color(0xFF121212)]
                  : [Colors.blue.shade50, Colors.purple.shade50, Colors.white],
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Big Logo Section
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 20),
                        child: Column(
                          children: [
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white60
                                    : Colors.blueAccent,
                                // gradient: LinearGradient(
                                //   colors: isDark
                                //       ? [Colors.white6]
                                //       : [Colors.purple.shade400, Colors.blue.shade500],
                                //   begin: Alignment.topLeft,
                                //   end: Alignment.bottomRight,
                                // ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: isDark
                                        ? Colors.white60.commonOpacity(0.3)
                                        : Colors.blueAccent.commonOpacity(0.4),
                                    blurRadius: 20,
                                    spreadRadius: 5,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.pin_rounded,
                                color: isDark
                                    ? Colors.blueAccent
                                    : Colors.white,
                                size: 60,
                              ),
                            ),
                            16.verticalSpace,
                            Text(
                              "4-Digit Passcode",
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white
                                    : Colors.blueAccent,
                              ),
                            ),
                            4.verticalSpace,
                            Text(
                              "Enter a 4-digit passcode to secure your account",
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isDark
                                    ? Colors.grey.shade400
                                    : Colors.grey.shade600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),

                      10.verticalSpace,

                      // Main Card
                      Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              // Current Passcode
                              _buildPasscodeInputRow(
                                controllers: _currentControllers,
                                focusNodes: _currentFocusNodes,
                                isVisible: _isCurrentVisible,
                                label: "Current Passcode",
                                icon: Icons.lock_open_rounded,
                                iconColor: theme.colorScheme.primary,
                              ),

                              10.verticalSpace,

                              // New Passcode
                              _buildPasscodeInputRow(
                                controllers: _newControllers,
                                focusNodes: _newFocusNodes,
                                isVisible: _isNewVisible,
                                label: "New Passcode",
                                icon: Icons.fingerprint,
                                iconColor: Colors.purple.shade700,
                              ),
                              10.verticalSpace,

                              // Confirm New Passcode
                              _buildPasscodeInputRow(
                                controllers: _confirmControllers,
                                focusNodes: _confirmFocusNodes,
                                isVisible: _isConfirmVisible,
                                label: "Confirm Passcode",
                                icon: Icons.lock_clock,
                                iconColor: Colors.green.shade700,
                              ),

                              // Match indicator
                              if (_areAllNewFieldsFilled() &&
                                  _areAllConfirmFieldsFilled())
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _getNewPasscode() ==
                                                _getConfirmPasscode()
                                            ? Icons.check_circle
                                            : Icons.error,
                                        size: 16,
                                        color:
                                            _getNewPasscode() ==
                                                _getConfirmPasscode()
                                            ? Colors.green
                                            : Colors.red,
                                      ),
                                      4.verticalSpace,
                                      Text(
                                        _getNewPasscode() ==
                                                _getConfirmPasscode()
                                            ? "Passcodes match"
                                            : "Passcodes do not match",
                                        style: TextStyle(
                                          fontSize: 13,
                                          color:
                                              _getNewPasscode() ==
                                                  _getConfirmPasscode()
                                              ? Colors.green
                                              : Colors.red,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              24.verticalSpace,

                              // Security Note
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.orange.commonOpacity(0.1)
                                      : Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.orange.shade200,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.security_rounded,
                                      color: Colors.orange.shade700,
                                      size: 20,
                                    ),
                                    8.horizontalSpace,
                                    Expanded(
                                      child: Text(
                                        "Use a 4-digit passcode that's easy to remember but hard for others to guess. Avoid sequential numbers (1234) or repeated digits (1111).",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark
                                              ? Colors.grey.shade300
                                              : Colors.grey.shade700,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      10.verticalSpace,
                      // Change Passcode Button

                      // // Forgot Passcode
                      // TextButton(
                      //   onPressed: _showForgotPasscodeDialog,
                      //   child: Text(
                      //     "Forgot Passcode?",
                      //     style: TextStyle(
                      //       color: isDark ? Colors.purple.shade300 : Colors.purple.shade700,
                      //       fontSize: 14,
                      //     ),
                      //   ),
                      // ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,

                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _changePasscode,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      // elevation: 2,
                      // backgroundColor: Colors.purple.shade600,
                      // foregroundColor: Colors.white,
                    ),
                    child: _isSaving
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              ),
                              12.horizontalSpace,
                              const Text("Changing Passcode..."),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.pin_rounded),
                              10.horizontalSpace,
                              Text(
                                "Change Passcode",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              20.verticalSpace,
            ],
          ),
        ),
      ),
    );
  }

  void _showForgotPasscodeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Reset Passcode"),
        content: const Text(
          "To reset your passcode, please contact support or verify your identity through the verification process.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to passcode reset flow
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
            child: const Text("Verify Identity"),
          ),
        ],
      ),
    );
  }
}
