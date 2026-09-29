
import 'package:di_cqur/core/utils/app_exports.dart';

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

  @override
  void dispose() {
    _oldPasscodeController.dispose();
    _newPasscodeController.dispose();
    _confirmPasscodeController.dispose();
    super.dispose();
  }

  void _updatePasscode() {
    if (_oldPasscodeController.text.isEmpty ||
        _newPasscodeController.text.isEmpty ||
        _confirmPasscodeController.text.isEmpty) {
      context.showError('Please fill in all passcode fields');
      return;
    }

    if (_newPasscodeController.text != _confirmPasscodeController.text) {
      context.showError('New passcodes do not match');
      return;
    }

    setState(() => _isUpdating = true);

    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => _isUpdating = false);
      context.showSuccess('Passcode updated successfully');
      Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      title: 'Update App Passcode',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            AppTextField(
              controller: _oldPasscodeController,
              hintText: 'Current Passcode',
              obscureText: _obscureOldPasscode,
              prefixIcon: Icons.lock_outline_rounded,
              suffixIcon: _obscureOldPasscode
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              onSuffixTap: () {
                setState(() => _obscureOldPasscode = !_obscureOldPasscode);
              },
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _newPasscodeController,
              hintText: 'New Passcode',
              obscureText: _obscureNewPasscode,
              prefixIcon: Icons.lock_reset_rounded,
              suffixIcon: _obscureNewPasscode
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              onSuffixTap: () {
                setState(() => _obscureNewPasscode = !_obscureNewPasscode);
              },
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _confirmPasscodeController,
              hintText: 'Confirm Passcode',
              obscureText: _obscureConfirmPasscode,
              prefixIcon: Icons.check_circle_outline_rounded,
              suffixIcon: _obscureConfirmPasscode
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              onSuffixTap: () {
                setState(
                    () => _obscureConfirmPasscode = !_obscureConfirmPasscode);
              },
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isUpdating ? null : _updatePasscode,
                child: _isUpdating
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Save Passcode'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
