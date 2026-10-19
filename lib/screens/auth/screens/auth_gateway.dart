import 'package:di_cqur/core/helper/biometric_helper.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/auth/passcode/passcode_screen.dart';
import 'package:di_cqur/screens/auth/repositories/auth_db_service.dart';
import 'package:di_cqur/screens/auth/screens/biometric_authentication.dart';
import 'package:di_cqur/screens/auth/screens/user_register_update.dart';

class AuthGatewayScreen extends StatefulWidget {
  final ScreenArgs args;
  final bool isFirstIn;

  AuthGatewayScreen({
    super.key,
    ScreenArgs? args,
    VoidCallback? onAuthSuccess,
    this.isFirstIn = false,
  }) : args = args ?? ScreenArgs(onAuthSuccess: onAuthSuccess);

  VoidCallback get onAuthSuccess =>
      args.onAuthSuccess ?? args.onSuccess ?? () {};

  @override
  State<AuthGatewayScreen> createState() => _AuthGatewayScreenState();
}

class _AuthGatewayScreenState extends State<AuthGatewayScreen> {
  String? _storedPasscode;
  bool _isBiometricEnabled = false;
  bool _loading = true;
  bool _manualPasscodeMode = false;
  bool _isBiometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _loadAuthConfig();
  }

  Future<void> _loadAuthConfig() async {
    if (!mounted) return;

    setState(() => _loading = true);

    final passcode = await AuthDbService.getStoredPasscode();
    final biometricEnabled = await AuthDbService.isBiometricEnabled();

    bool biometricAvailable = false;

    if (biometricEnabled) {
      biometricAvailable = await checkBiometricAvailable();
    }

    if (mounted) {
      setState(() {
        _storedPasscode = passcode;
        _isBiometricEnabled = biometricEnabled;
        _isBiometricAvailable = biometricAvailable;
        _loading = false;
        _manualPasscodeMode = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_loading) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Center(
          child: CircularProgressIndicator(color: colorScheme.primary),
        ),
      );
    }

    if (_storedPasscode == null || _storedPasscode!.isEmpty) {
      return UserFormPage(
        onRegistered: () async {
          await _loadAuthConfig();
          if (mounted) {
            if (_storedPasscode != null && _storedPasscode!.isNotEmpty) {
              widget.onAuthSuccess();
            } else {
              setState(() {});
            }
          }
        },
      );
    }

    if (_isBiometricEnabled && _isBiometricAvailable && !_manualPasscodeMode) {
      return BiometricAuthCard(
        onSuccess: widget.onAuthSuccess,
        onFallback: () {
          setState(() => _manualPasscodeMode = true);
        },
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          PasscodeScreen(
            storedPasscode: _storedPasscode,
            isFirstIn: widget.isFirstIn,
            onSuccess: widget.onAuthSuccess,
          ),
          if (_isBiometricEnabled && _isBiometricAvailable)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 8, left: 12),
                child: IconButton(
                  icon: Icon(
                    Icons.fingerprint,
                    size: 32,
                    color: colorScheme.primary,
                  ),
                  onPressed: () => setState(() => _manualPasscodeMode = false),
                  tooltip: "Use Biometrics",
                  style: IconButton.styleFrom(
                    backgroundColor: colorScheme.surface.commonOpacity(0.8),
                    shadowColor: colorScheme.shadow,
                    elevation: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
