import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class UpdatePasscodePage extends StatefulWidget {
  const UpdatePasscodePage({super.key});

  @override
  State<UpdatePasscodePage> createState() => _UpdatePasscodePageState();
}

class _UpdatePasscodePageState extends State<UpdatePasscodePage> {
  final TextEditingController _oldPasscodeController = TextEditingController();
  final TextEditingController _newPasscodeController = TextEditingController();
  final TextEditingController _confirmPasscodeController = TextEditingController();

  bool _obscureOldPasscode = true;
  bool _obscureNewPasscode = true;
  bool _obscureConfirmPasscode = true;
  bool _isUpdating = false;
  bool _showStrengthMeter = false;
  String _strengthMessage = '';
  Color _strengthColor = Colors.grey;

  // Password strength regex patterns
  final RegExp _hasDigit = RegExp(r'[0-9]');
  final RegExp _hasSpecialChar = RegExp(r'[!@#$%^&*(),.?":{}|<>]');
  final RegExp _hasUpperCase = RegExp(r'[A-Z]');
  final RegExp _hasLowerCase = RegExp(r'[a-z]');

  @override
  void dispose() {
    _oldPasscodeController.dispose();
    _newPasscodeController.dispose();
    _confirmPasscodeController.dispose();
    super.dispose();
  }

  void _checkPasswordStrength(String password) {
    if (password.isEmpty) {
      setState(() {
        _showStrengthMeter = false;
        _strengthMessage = '';
        _strengthColor = Colors.grey;
      });
      return;
    }

    int strength = 0;
    String message = '';

    // Length check
    if (password.length >= 8) strength += 1;
    if (password.length >= 12) strength += 1;

    // Character type checks
    if (_hasDigit.hasMatch(password)) strength += 1;
    if (_hasSpecialChar.hasMatch(password)) strength += 1;
    if (_hasUpperCase.hasMatch(password)) strength += 1;
    if (_hasLowerCase.hasMatch(password)) strength += 1;

    // Determine strength level
    if (strength <= 2) {
      message = 'Weak password';
      _strengthColor = Colors.red;
    } else if (strength <= 4) {
      message = 'Moderate password';
      _strengthColor = Colors.orange;
    } else if (strength <= 6) {
      message = 'Strong password';
      _strengthColor = Colors.green;
    } else {
      message = 'Very strong password';
      _strengthColor = Colors.green.shade700;
    }

    setState(() {
      _showStrengthMeter = true;
      _strengthMessage = message;
      _strengthColor = _strengthColor;
    });
  }

  void _updatePasscode() async {
    // Validate inputs
    if (_oldPasscodeController.text.isEmpty) {
      _showMessage('Please enter your current passcode', isError: true);
      return;
    }

    if (_newPasscodeController.text.isEmpty) {
      _showMessage('Please enter new passcode', isError: true);
      return;
    }

    if (_confirmPasscodeController.text.isEmpty) {
      _showMessage('Please confirm new passcode', isError: true);
      return;
    }

    if (_newPasscodeController.text != _confirmPasscodeController.text) {
      _showMessage('New passcodes do not match', isError: true);
      return;
    }

    if (_newPasscodeController.text.length < 4) {
      _showMessage('Passcode must be at least 4 characters', isError: true);
      return;
    }

    if (_oldPasscodeController.text == _newPasscodeController.text) {
      _showMessage('New passcode must be different from old passcode', isError: true);
      return;
    }

    // Simulate API call
    setState(() => _isUpdating = true);

    // Simulate network delay
    await Future.delayed(const Duration(seconds: 2));

    // In real app, verify old passcode with API first
    // Then update with new passcode

    // Success
    setState(() => _isUpdating = false);

    // Clear fields
    _oldPasscodeController.clear();
    _newPasscodeController.clear();
    _confirmPasscodeController.clear();

    // Show success message
    _showMessage('Passcode updated successfully', isError: false);

    // Haptic feedback
    HapticFeedback.lightImpact();

    // Close page after delay
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pop(context);
      }
    });
  }

  void _showMessage(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? Colors.orange.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _resetForm() {
    setState(() {
      _oldPasscodeController.clear();
      _newPasscodeController.clear();
      _confirmPasscodeController.clear();
      _showStrengthMeter = false;
      _strengthMessage = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: const Text(
          'Update Passcode',
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      //  backgroundColor: Colors.transparent,
        elevation: 0,
       // foregroundColor: Theme.of(context).colorScheme.primary,
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _resetForm,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reset form',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.indigo.shade50,
              Colors.purple.shade50,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              // Header Card
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                color: Colors.white.withOpacity(0.9),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.indigo.shade100,
                              Colors.purple.shade100,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_reset_rounded,
                          color: Colors.indigo,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Change Security Passcode',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Update your security passcode for enhanced protection',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Main Form Card
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: Colors.grey.shade200,
                    width: 1,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white,
                        Colors.indigo.shade50,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        // Current Passcode
                        _buildPasscodeField(
                          controller: _oldPasscodeController,
                          label: 'Current Passcode',
                          hintText: 'Enter your current passcode',
                          obscureText: _obscureOldPasscode,
                          onVisibilityToggle: () {
                            setState(() => _obscureOldPasscode = !_obscureOldPasscode);
                          },
                          icon: Icons.lock_outline_rounded,
                          iconColor: Colors.grey,
                        ),

                        const SizedBox(height: 24),

                        // New Passcode
                        _buildPasscodeField(
                          controller: _newPasscodeController,
                          label: 'New Passcode',
                          hintText: 'Enter new passcode',
                          obscureText: _obscureNewPasscode,
                          onVisibilityToggle: () {
                            setState(() => _obscureNewPasscode = !_obscureNewPasscode);
                          },
                          onChanged: (value) {
                            _checkPasswordStrength(value);
                          },
                          icon: Icons.lock_reset_rounded,
                          iconColor: Colors.indigo,
                          isNew: true,
                        ),

                        // Password Strength Meter
                        if (_showStrengthMeter)
                          Padding(
                            padding: const EdgeInsets.only(top: 12, left: 12),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.security_rounded,
                                  color: _strengthColor,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _strengthMessage,
                                  style: TextStyle(
                                    color: _strengthColor,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 24),

                        // Confirm New Passcode
                        _buildPasscodeField(
                          controller: _confirmPasscodeController,
                          label: 'Confirm New Passcode',
                          hintText: 'Re-enter new passcode',
                          obscureText: _obscureConfirmPasscode,
                          onVisibilityToggle: () {
                            setState(() => _obscureConfirmPasscode = !_obscureConfirmPasscode);
                          },
                          icon: Icons.verified_outlined,
                          iconColor: Colors.green,
                          showMatchIndicator: _newPasscodeController.text.isNotEmpty &&
                              _confirmPasscodeController.text.isNotEmpty,
                          isMatch: _newPasscodeController.text == _confirmPasscodeController.text,
                        ),

                        const SizedBox(height: 32),

                        // Passcode Requirements
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.shade200,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    color: Colors.indigo,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Passcode Requirements',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade800,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _buildRequirement(
                                'At least 4 characters long',
                                _newPasscodeController.text.length >= 4,
                              ),
                              _buildRequirement(
                                'Should be different from old passcode',
                                _oldPasscodeController.text != _newPasscodeController.text ||
                                    _newPasscodeController.text.isEmpty,
                              ),
                              _buildRequirement(
                                'New passcodes must match',
                                _newPasscodeController.text == _confirmPasscodeController.text ||
                                    _newPasscodeController.text.isEmpty,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'For stronger security, use 8+ characters with mix of letters, numbers, and symbols.',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Update Button
                        SizedBox(
                          height: 56,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isUpdating ? null : _updatePasscode,
                            style: ElevatedButton.styleFrom(
                              // backgroundColor: Colors.indigo.shade600,
                              // foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 2,
                              shadowColor: Colors.indigo.withOpacity(0.3),
                            ),
                            child: _isUpdating
                                ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Text('Updating...'),
                              ],
                            )
                                : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.update_rounded),
                                SizedBox(width: 10),
                                Text(
                                  'Update Passcode',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Forgot Passcode
                        TextButton.icon(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Row(
                                  children: [
                                    Icon(Icons.help_outline_rounded),
                                    SizedBox(width: 12),
                                    Text('Forgot Passcode?'),
                                  ],
                                ),
                                content: const Text(
                                  'If you have forgotten your current passcode, you will need to reset it using email verification or security questions.',
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Cancel'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      // Navigate to reset passcode flow
                                    },
                                    child: const Text('Reset Passcode'),
                                  ),
                                ],
                              ),
                            );
                          },
                          icon: const Icon(Icons.help_outline_rounded, size: 18),
                          label: const Text('Forgot current passcode?'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Security Tips Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.security_rounded,
                            color: Colors.green,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Security Tips',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildSecurityTip(
                        'Use a unique passcode not used for other accounts',
                        Icons.fingerprint_rounded,
                      ),
                      _buildSecurityTip(
                        'Avoid obvious patterns like 1234 or 0000',
                        Icons.block_rounded,
                      ),
                      _buildSecurityTip(
                        'Consider using a longer passphrase for better security',
                        Icons.lock_clock_rounded,
                      ),
                      _buildSecurityTip(
                        'Update your passcode regularly for enhanced protection',
                        Icons.update_rounded,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPasscodeField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    required bool obscureText,
    required VoidCallback onVisibilityToggle,
    required IconData icon,
    required Color iconColor,
    Function(String)? onChanged,
    bool isNew = false,
    bool showMatchIndicator = false,
    bool isMatch = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800,
              ),
            ),
            if (showMatchIndicator) ...[
              const SizedBox(width: 8),
              Icon(
                isMatch ? Icons.check_circle : Icons.error_outline,
                color: isMatch ? Colors.green : Colors.orange,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                isMatch ? 'Matches' : 'Does not match',
                style: TextStyle(
                  color: isMatch ? Colors.green : Colors.orange,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscureText,
          onChanged: onChanged,
          maxLength: isNew ? 32 : 16, // Allow longer for new passcodes
          keyboardType: TextInputType.visiblePassword,
          inputFormatters: [
            FilteringTextInputFormatter.deny(RegExp(r'\s')), // No spaces
          ],
          style: const TextStyle(
            letterSpacing: 1.5,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(color: Colors.grey.shade500),
            prefixIcon: Icon(icon, color: iconColor),
            suffixIcon: IconButton(
              onPressed: onVisibilityToggle,
              icon: Icon(
                obscureText ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                color: Colors.grey.shade600,
              ),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: iconColor),
            ),
            filled: true,
            fillColor: Colors.white,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          ),
        ),
      ],
    );
  }

  Widget _buildRequirement(String text, bool isMet) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle_rounded : Icons.circle_outlined,
            color: isMet ? Colors.green : Colors.grey.shade400,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: isMet ? Colors.grey.shade700 : Colors.grey.shade500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityTip(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: Colors.indigo.shade400,
            size: 18,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}