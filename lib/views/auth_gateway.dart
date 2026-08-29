import 'package:di_cqur/repository/auth_db_service.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/passcode_screen.dart';
import 'package:di_cqur/views/user_register_update.dart';
import '../helper/biomatric_check_helper.dart';
import 'biometric_authentication.dart';

class AuthGatewayScreen extends StatefulWidget {
  final VoidCallback onAuthSuccess;
  final bool isFirstIn;

  const AuthGatewayScreen({
    super.key,
    required this.onAuthSuccess,
    this.isFirstIn = false,
  });

  @override
  State<AuthGatewayScreen> createState() => _AuthGatewayScreenState();
}

class _AuthGatewayScreenState extends State<AuthGatewayScreen> {
  String? _storedPasscode;
  bool _isBiometricEnabled = false;
  bool _loading = true;
  bool _manualPasscodeMode = false; // Tracks if user clicked "Use Passcode"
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

  // Future<void> _loadAuthConfig() async {
  //   if (!mounted) return;
  //   setState(() => _loading = true);
  //
  //   // Fetch both values from your database service
  //   final passcode = await AuthDbService.getStoredPasscode();
  //   final biometric = await AuthDbService.isBiometricEnabled();
  //
  //   if (mounted) {
  //     setState(() {
  //       _storedPasscode = passcode;
  //       _isBiometricEnabled = biometric;
  //       _loading = false;
  //       _manualPasscodeMode = false; // Reset mode on reload
  //     });
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // 0. LOADING STATE
    if (_loading) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Center(
          child: CircularProgressIndicator(color: colorScheme.primary),
        ),
      );
    }

    // // 1. REGISTER MODE: If no passcode is stored, show the Setup UI
    // if (_storedPasscode == null || _storedPasscode!.isEmpty) {
    //   return
    //     PasscodeScreen(
    //    // isSetupMode: false,
    //     onSuccess: () {
    //       widget.onAuthSuccess;
    //       //_loadAuthConfig(); // Reload after registration to move to Biometric/Lock state
    //     },
    //   );
    // }
    if (_storedPasscode == null || _storedPasscode!.isEmpty) {
      debugPrint('================ AUTH CHECK ================');
      debugPrint('_storedPasscode: $_storedPasscode');
      debugPrint('Showing UserFormPage (No passcode found)');
      debugPrint('============================================');

      return UserFormPage(
        onRegistered: () async {
          debugPrint('=========== USER REGISTERED ===========');
          debugPrint('Reloading auth configuration...');

          await _loadAuthConfig();

          debugPrint('Auth config reloaded');
          debugPrint('_storedPasscode after reload: $_storedPasscode');

          if (mounted) {
            debugPrint('Calling setState()');
            setState(() {});
          }

          debugPrint('=======================================');
        },
      );
    }
    // if (_storedPasscode == null || _storedPasscode!.isEmpty) {
    //   return UserFormPage(
    //     onRegistered: () async {
    //       await _loadAuthConfig();
    //      // await _loadPasscode();
    //       if (mounted) {
    //         setState(() {});
    //       }
    //     },
    //   );
    // }
    // 2. BIOMETRIC MODE: Show if enabled AND user hasn't manually switched to passcode
    // if (_isBiometricEnabled && !_manualPasscodeMode) {
    if (_isBiometricEnabled && _isBiometricAvailable && !_manualPasscodeMode) {
      return BiometricAuthCard(
        onSuccess: widget.onAuthSuccess,
        onFallback: () {
          setState(() => _manualPasscodeMode = true);
        },
      );
    }

    // 3. PASSCODE MODE: Fallback for biometric or if biometric is disabled
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          PasscodeScreen(
            storedPasscode: _storedPasscode,
            //isSetupMode: false,
            isFirstIn: widget.isFirstIn,
            onSuccess: widget.onAuthSuccess,
          ),

          // Floating "Back to Biometric" button
          // if (_isBiometricEnabled)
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
