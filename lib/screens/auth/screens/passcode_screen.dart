import 'package:di_cqur/core/utils/app_back_button.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/auth/repositories/auth_db_service.dart';

class PasscodeScreen extends StatefulWidget {
  final ScreenArgs args;
  final String? storedPasscode;
  final bool isFirstIn;

  PasscodeScreen({
    super.key,
    ScreenArgs? args,
    VoidCallback? onSuccess,
    this.storedPasscode,
    this.isFirstIn = false,
  }) : args = args ?? ScreenArgs(onSuccess: onSuccess);

  VoidCallback get onSuccess => args.onSuccess ?? () {};

  @override
  State<PasscodeScreen> createState() => _PasscodeScreenState();
}

class _PasscodeScreenState extends State<PasscodeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const int _passcodeLength = 4;
  static const int _maxAttempts = 5;

  final List<String> _enteredPasscode = [];

  late final AnimationController _shakeController;

  String? _storedPasscode;
  String _errorMessage = '';

  int _remainingAttempts = _maxAttempts;

  bool _isLoading = true;
  bool _showError = false;
  bool _obscurePasscode = true;
  bool _isLocked = false;

  bool get _hasStoredPasscode =>
      widget.storedPasscode?.isNotEmpty == true ||
      _storedPasscode?.isNotEmpty == true;

  @override
  void initState() {
    super.initState();

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    WidgetsBinding.instance.addObserver(this);
    _loadPasscode();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 [PasscodeScreen] Resumed - Refreshing passcode");
      _loadPasscode();
    }
  }

  Future<void> _loadPasscode() async {
    try {
      await AppPreferences.reload();
      final passcode = await AuthDbService.getStoredPasscode();

      if (!mounted) return;

      setState(() {
        _storedPasscode = passcode;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _showError = true;
        _errorMessage = 'Unable to load passcode.';
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shakeController.dispose();
    super.dispose();
  }

  void _onNumberPressed(String number) {
    if (_isLoading || _isLocked) return;
    if (!_hasStoredPasscode) {
      _showMessage('Please register first.');
      return;
    }

    if (_enteredPasscode.length >= _passcodeLength) return;
    HapticFeedback.lightImpact();

    setState(() {
      _clearError();
      _enteredPasscode.add(number);
    });

    if (_enteredPasscode.length == _passcodeLength) {
      _verifyPasscode();
    }
  }

  void _onDeletePressed() {
    if (_isLoading || _isLocked) return;
    if (_enteredPasscode.isEmpty) return;

    HapticFeedback.lightImpact();

    setState(() {
      _clearError();
      _enteredPasscode.removeLast();
    });
  }

  void _verifyPasscode() {
    final enteredPasscode = _enteredPasscode.join();

    final savedPasscode = widget.storedPasscode ?? _storedPasscode;

    if (savedPasscode == null || savedPasscode.isEmpty) {
      _showMessage('Passcode is not configured.');
      return;
    }

    if (enteredPasscode == savedPasscode) {
      _onSuccess();
      return;
    }

    _remainingAttempts--;

    if (_remainingAttempts <= 0) {
      _lockOut();
      return;
    }

    _showErrorMessage(
      'Incorrect passcode. $_remainingAttempts '
      'attempt${_remainingAttempts == 1 ? '' : 's'} remaining.',
    );

    _clearPasscode();
  }

  void _onSuccess() {
    HapticFeedback.heavyImpact();

    if (!mounted) return;

    widget.onSuccess();
  }

  void _showErrorMessage(String message) {
    if (!mounted) return;

    HapticFeedback.heavyImpact();

    setState(() {
      _showError = true;
      _errorMessage = message;
    });

    _shakeController.forward(from: 0);
  }

  void _showMessage(String message) {
    if (!mounted) return;

    setState(() {
      _showError = true;
      _errorMessage = message;
    });

    _shakeController.forward(from: 0);
  }

  void _clearError() {
    _showError = false;
    _errorMessage = '';
  }

  void _clearPasscode() {
    if (!mounted) return;

    setState(() {
      _enteredPasscode.clear();
    });
  }

  void _lockOut() {
    if (!mounted) return;

    HapticFeedback.heavyImpact();

    setState(() {
      _isLocked = true;
      _showError = true;
      _errorMessage = 'Too many incorrect attempts.';
      _enteredPasscode.clear();
    });

    _shakeController.forward(from: 0);
  }

  void _toggleObscure() {
    setState(() {
      _obscurePasscode = !_obscurePasscode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return CustomScaffold(
      safeAreaTop: false,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors.primary.withValues(alpha: 0.06),
              colors.secondary.withValues(alpha: 0.04),
              colors.surface,
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            50.verticalSpace,
            if (!widget.isFirstIn)
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: AppBackButton(),
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 32, 16, 20),
                child: Column(
                  children: [
                    _buildHeader(context),
                    28.verticalSpace,
                    _buildPasscodeDots(context),
                    12.verticalSpace,
                    _buildVisibilityButton(context),
                    16.verticalSpace,
                    _buildErrorMessage(context),
                  ],
                ),
              ),
            ),
            _buildNumberPad(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      children: [
        AnimatedBuilder(
          animation: _shakeController,
          builder: (context, child) {
            final shake = _showError
                ? TweenSequence<double>([
                    TweenSequenceItem(
                      tween: Tween(begin: 0, end: -10),
                      weight: 1,
                    ),
                    TweenSequenceItem(
                      tween: Tween(begin: -10, end: 10),
                      weight: 2,
                    ),
                    TweenSequenceItem(
                      tween: Tween(begin: 10, end: -6),
                      weight: 2,
                    ),
                    TweenSequenceItem(
                      tween: Tween(begin: -6, end: 4),
                      weight: 2,
                    ),
                    TweenSequenceItem(
                      tween: Tween(begin: 4, end: 0),
                      weight: 1,
                    ),
                  ]).animate(_shakeController).value
                : 0.0;

            return Transform.translate(offset: Offset(shake, 0), child: child);
          },
          child: Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _showError
                  ? colors.errorContainer
                  : colors.primaryContainer,
              boxShadow: [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: 0.12),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(
              _showError
                  ? Icons.error_outline_rounded
                  : Icons.lock_outline_rounded,
              size: 58,
              color: _showError ? colors.error : colors.primary,
            ),
          ),
        ),
        28.verticalSpace,
        Text(
          _isLocked ? 'Passcode Locked' : 'Enter Passcode',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.onSurface,
          ),
        ),
        10.verticalSpace,
        Text(
          _isLocked
              ? 'Too many incorrect attempts. Please try again later.'
              : 'Enter your 4-digit passcode to continue',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildPasscodeDots(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_passcodeLength, (index) {
        final isFilled = index < _enteredPasscode.length;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isFilled ? colors.primary : colors.surfaceContainerHighest,
            border: Border.all(
              color: isFilled ? colors.primary : colors.outlineVariant,
              width: 1.5,
            ),
          ),
          child: !_obscurePasscode && isFilled
              ? Center(
                  child: Text(
                    _enteredPasscode[index],
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: colors.onPrimary,
                    ),
                  ),
                )
              : null,
        );
      }),
    );
  }

  Widget _buildVisibilityButton(BuildContext context) {
    return TextButton.icon(
      onPressed: _isLocked ? null : _toggleObscure,
      icon: Icon(
        _obscurePasscode
            ? Icons.visibility_off_outlined
            : Icons.visibility_outlined,
        size: 18,
      ),
      label: Text(_obscurePasscode ? 'Show numbers' : 'Hide numbers'),
    );
  }

  Widget _buildErrorMessage(BuildContext context) {
    if (!_showError) {
      return const SizedBox(height: 52);
    }

    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.error.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 20, color: colors.error),
          10.horizontalSpace,
          Expanded(
            child: Text(
              _errorMessage,
              style: TextStyle(
                color: colors.onErrorContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberPad(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 3,
        crossAxisSpacing: 14,
        mainAxisSpacing: 12,
        childAspectRatio: 1.65,
        children: [
          ...List.generate(9, (index) {
            final number = '${index + 1}';

            return _NumberButton(
              label: number,
              enabled: !_isLoading && !_isLocked,
              onTap: () => _onNumberPressed(number),
            );
          }),
          const SizedBox.shrink(),
          _NumberButton(
            label: '0',
            enabled: !_isLoading && !_isLocked,
            onTap: () => _onNumberPressed('0'),
          ),
          _NumberButton(
            icon: Icons.backspace_outlined,
            enabled: !_isLoading && !_isLocked && _enteredPasscode.isNotEmpty,
            onTap: _onDeletePressed,
          ),
        ],
      ),
    );
  }
}

class _NumberButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool enabled;

  const _NumberButton({
    this.label,
    this.icon,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: enabled
                ? colors.surface
                : colors.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colors.outlineVariant.withValues(
                alpha: enabled ? 0.7 : 0.3,
              ),
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: colors.shadow.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: label != null
                ? Text(
                    label!,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w600,
                      color: enabled
                          ? colors.onSurface
                          : colors.onSurfaceVariant.withValues(alpha: 0.4),
                    ),
                  )
                : Icon(
                    icon,
                    size: 24,
                    color: enabled
                        ? colors.onSurfaceVariant
                        : colors.onSurfaceVariant.withValues(alpha: 0.4),
                  ),
          ),
        ),
      ),
    );
  }
}
