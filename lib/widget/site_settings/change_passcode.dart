import 'package:di_cqur/cubits/sync_time/sync_time_cubit.dart';
import 'package:di_cqur/utils/app_exports.dart';

import '../../cubits/controls/controls_cubit.dart';
import '../../repository/site_repo.dart';
import '../../shared_preference/passcode_prefs.dart';

class ChangePasscodePage extends StatefulWidget {
  final String siteName;
  final String panelPin;
  final String simNumber;

  const ChangePasscodePage({
    required this.siteName,
    required this.panelPin,
    required this.simNumber,
    super.key,
  });

  @override
  State<ChangePasscodePage> createState() => _ChangePasscodePageState();
}

class _ChangePasscodePageState extends State<ChangePasscodePage> {
  static const int _pinLength = 4;

  final SiteRepository _repository = SiteRepository();

  late final TextEditingController _currentController;
  late final TextEditingController _newController;
  late final TextEditingController _confirmController;

  late final FocusNode _currentFocus;
  late final FocusNode _newFocus;
  late final FocusNode _confirmFocus;

  bool _isSaving = false;
  bool _showCurrent = false;
  bool _showNew = false;
  bool _showConfirm = false;

  String? _pendingNewPasscode;
  bool _changeStarted = false;
  bool _syncResultHandled = false;

  int _currentActiveIndex = 0;
  int _newActiveIndex = 0;
  int _confirmActiveIndex = 0;

  int _currentLastLength = 0;
  int _newLastLength = 0;
  int _confirmLastLength = 0;

  @override
  void initState() {
    super.initState();

    _currentController = TextEditingController();
    _newController = TextEditingController();
    _confirmController = TextEditingController();

    _currentFocus = FocusNode();
    _newFocus = FocusNode();
    _confirmFocus = FocusNode();

    _currentFocus.addListener(_rebuild);
    _newFocus.addListener(_rebuild);
    _confirmFocus.addListener(_rebuild);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<SyncTimeCubit>().checkStatus(
        widget.simNumber,
        ConfigType.passcode,
      );
    });
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  String get _currentPin => _currentController.text.trim();

  String get _newPin => _newController.text.trim();

  String get _confirmPin => _confirmController.text.trim();

  bool get _pinsMatch =>
      _newPin.length == _pinLength &&
      _confirmPin.length == _pinLength &&
      _newPin == _confirmPin;

  bool get _formComplete =>
      _currentPin.length == _pinLength &&
      _newPin.length == _pinLength &&
      _confirmPin.length == _pinLength &&
      _pinsMatch;

  int _activeIndex(FocusNode node) {
    if (node == _currentFocus) return _currentActiveIndex;
    if (node == _newFocus) return _newActiveIndex;
    return _confirmActiveIndex;
  }

  void _setActiveIndex(FocusNode node, int index) {
    final safe = index.clamp(0, _pinLength - 1);

    if (node == _currentFocus) {
      _currentActiveIndex = safe;
    } else if (node == _newFocus) {
      _newActiveIndex = safe;
    } else {
      _confirmActiveIndex = safe;
    }

    node.requestFocus();
    _rebuild();
  }

  TextEditingController _controllerFor(FocusNode node) {
    if (node == _currentFocus) return _currentController;
    if (node == _newFocus) return _newController;
    return _confirmController;
  }

  int _lastLength(TextEditingController controller) {
    if (controller == _currentController) return _currentLastLength;
    if (controller == _newController) return _newLastLength;
    return _confirmLastLength;
  }

  void _saveLength(TextEditingController controller) {
    if (controller == _currentController) {
      _currentLastLength = controller.text.length;
    } else if (controller == _newController) {
      _newLastLength = controller.text.length;
    } else {
      _confirmLastLength = controller.text.length;
    }
  }

  void _selectPinBox(
    TextEditingController controller,
    FocusNode node,
    int index,
  ) {
    _setActiveIndex(node, index);

    final length = controller.text.length;
    final safeIndex = index.clamp(0, _pinLength - 1);

    if (length == 0) {
      controller.selection = const TextSelection.collapsed(offset: 0);
    } else if (safeIndex < length) {
      // Select the tapped digit. Typing replaces it and Backspace clears it.
      controller.selection = TextSelection(
        baseOffset: safeIndex,
        extentOffset: safeIndex + 1,
      );
    } else {
      controller.selection = TextSelection.collapsed(offset: length);
    }
  }

  void _handlePinChanged({
    required TextEditingController controller,
    required FocusNode node,
    required FocusNode? nextFocus,
  }) {
    if (!mounted) return;

    final oldLength = _lastLength(controller);
    final newLength = controller.text.length;
    final selection = controller.selection;
    final cursor = selection.isValid
        ? selection.baseOffset.clamp(0, newLength)
        : newLength;

    _saveLength(controller);

    // Deleting a digit, including the first digit, keeps the active box at
    // the cursor position.
    if (newLength < oldLength) {
      _setActiveIndex(node, cursor.clamp(0, _pinLength - 1));
      return;
    }

    // Editing an already-complete PIN should stay on the selected box.
    if (oldLength == _pinLength && newLength == _pinLength) {
      _setActiveIndex(node, (cursor - 1).clamp(0, _pinLength - 1));
      return;
    }

    if (newLength < _pinLength) {
      _setActiveIndex(node, newLength);
      return;
    }

    // Four digits entered -> automatically move to next PIN field.
    if (nextFocus != null) {
      Future.delayed(const Duration(milliseconds: 80), () {
        if (!mounted) return;
        _setActiveIndex(nextFocus, 0);
        _controllerFor(nextFocus).selection = const TextSelection.collapsed(
          offset: 0,
        );
      });
    } else {
      _setActiveIndex(node, _pinLength - 1);
      node.unfocus();
    }
  }

  String? _validate() {
    if (_currentPin.length != _pinLength) {
      return 'Current passcode must contain 4 digits';
    }
    if (_newPin.length != _pinLength) {
      return 'New passcode must contain 4 digits';
    }
    if (_confirmPin.length != _pinLength) {
      return 'Confirm passcode must contain 4 digits';
    }
    if (_currentPin == _newPin) {
      return 'New passcode must be different from current';
    }
    if (!_pinsMatch) {
      return 'New passcodes do not match';
    }
    return null;
  }

  Future<bool> _verifyCurrentPin() async {
    try {
      final site = await _repository.getByPhone(widget.simNumber);
      final saved = site?.panelPin;

      if (saved == null || saved.isEmpty) {
        return _currentPin == widget.panelPin;
      }
      return saved == _currentPin;
    } catch (e, stack) {
      debugPrint('Verify passcode error: $e');
      debugPrintStack(stackTrace: stack);
      return false;
    }
  }

  Future<void> _changePasscode() async {
    if (_isSaving) return;

    final error = _validate();
    if (error != null) {
      _message(error, error: true);
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _isSaving = true;
      _pendingNewPasscode = _newPin;
      _changeStarted = true;
      _syncResultHandled = false;
    });

    try {
      final verified = await _verifyCurrentPin();

      if (!mounted) return;

      if (!verified) {
        _currentController.clear();
        _currentLastLength = 0;
        _currentActiveIndex = 0;
        _resetOperation();
        _message('Current passcode is incorrect', error: true);
        _currentFocus.requestFocus();
        return;
      }

      await AppPreferences.setPendingPasscode(widget.simNumber, _newPin);

      if (!mounted) return;

      context.read<SyncTimeCubit>().startSync(
        widget.simNumber,
        ConfigType.passcode,
      );

      await context.read<ControlCubit>().changePasscode(
        widget.simNumber,
        _newPin,
      );
    } catch (e, stack) {
      debugPrint('Change passcode error: $e');
      debugPrintStack(stackTrace: stack);

      if (!mounted) return;
      _resetOperation();
      _message('Unable to change passcode. Please try again.', error: true);
    }
  }

  Future<void> _saveConfirmedPin() async {
    final pin = _pendingNewPasscode;
    if (pin == null || pin.isEmpty) {
      throw StateError('Pending passcode is missing.');
    }

    await _repository.updatePanelPinBySim(widget.simNumber, pin);
    await PasscodeService().savePasscode(widget.simNumber, pin);
  }

  void _resetOperation() {
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _pendingNewPasscode = null;
      _changeStarted = false;
      _syncResultHandled = false;
    });
  }

  void _clearInputs() {
    _currentController.clear();
    _newController.clear();
    _confirmController.clear();

    _currentLastLength = 0;
    _newLastLength = 0;
    _confirmLastLength = 0;

    _currentActiveIndex = 0;
    _newActiveIndex = 0;
    _confirmActiveIndex = 0;

    _showCurrent = false;
    _showNew = false;
    _showConfirm = false;

    FocusManager.instance.primaryFocus?.unfocus();
    _rebuild();
  }

  void _toggleVisibility(String type) {
    if (!mounted) return;

    setState(() {
      if (type == 'current') {
        _showCurrent = !_showCurrent;
      } else if (type == 'new') {
        _showNew = !_showNew;
      } else {
        _showConfirm = !_showConfirm;
      }
    });
  }

  void _message(String text, {required bool error}) {
    if (!mounted) return;

    final theme = Theme.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          backgroundColor: error
              ? theme.colorScheme.error
              : Colors.green.shade600,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              Icon(
                error
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
              ),
              10.horizontalSpace,
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Widget _header() {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primary, primary.commonOpacity(.70)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: primary.commonOpacity(.20),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: const Icon(
            Icons.lock_reset_rounded,
            color: Colors.white,
            size: 34,
          ),
        ),
        14.verticalSpace,
        Text(
          'Change Passcode',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        5.verticalSpace,
        Text(
          'Update the security PIN for ${widget.siteName}',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _infoBox() {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: primary.commonOpacity(.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.commonOpacity(.10)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: primary.commonOpacity(.10),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.info_outline_rounded, size: 19, color: primary),
          ),
          10.horizontalSpace,
          Expanded(
            child: Text(
              'Enter your current PIN and choose a new 4-digit PIN.',
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pinSection({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool visible,
    required String visibilityType,
    required FocusNode? nextFocus,
  }) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final value = controller.text;
    final active = _activeIndex(focusNode);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: dark
            ? theme.colorScheme.surfaceContainerHighest
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: dark ? Colors.white.commonOpacity(.08) : Colors.grey.shade200,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.commonOpacity(dark ? .18 : .10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              11.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    2.verticalSpace,
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _isSaving
                    ? null
                    : () => _toggleVisibility(visibilityType),
                icon: Icon(
                  visible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          15.verticalSpace,
          SizedBox(
            height: 58,
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0,
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        keyboardType: TextInputType.number,
                        textInputAction: nextFocus == null
                            ? TextInputAction.done
                            : TextInputAction.next,
                        maxLength: _pinLength,
                        autocorrect: false,
                        enableSuggestions: false,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(_pinLength),
                        ],
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          counterText: '',
                        ),
                        onChanged: (_) {
                          _handlePinChanged(
                            controller: controller,
                            node: focusNode,
                            nextFocus: nextFocus,
                          );
                        },
                        onSubmitted: (_) {
                          if (nextFocus != null) {
                            final nextController = _controllerFor(nextFocus);

                            _setActiveIndex(nextFocus, 0);

                            nextController.selection =
                                const TextSelection.collapsed(offset: 0);
                          } else {
                            _setActiveIndex(focusNode, _pinLength - 1);
                            focusNode.unfocus();
                          }
                        },
                      ),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(_pinLength, (index) {
                    final hasValue = index < value.length;
                    final isActive = focusNode.hasFocus && index == active;
                    final border = isActive
                        ? color
                        : hasValue
                        ? color.commonOpacity(.35)
                        : dark
                        ? Colors.white.commonOpacity(.12)
                        : Colors.grey.shade300;

                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: index == _pinLength - 1 ? 0 : 9,
                        ),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            _selectPinBox(controller, focusNode, index);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            height: 58,
                            decoration: BoxDecoration(
                              color: dark
                                  ? theme.colorScheme.surface
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: border,
                                width: isActive ? 2 : 1,
                              ),
                            ),
                            child: Center(
                              child: hasValue
                                  ? Text(
                                      visible ? value[index] : '•',
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            fontSize: 23,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          11.verticalSpace,
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: value.length / _pinLength,
                    minHeight: 4,
                    backgroundColor: color.commonOpacity(.08),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ),
              9.horizontalSpace,
              Text(
                '${value.length}/$_pinLength',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _matchIndicator() {
    if (_newPin.length != _pinLength || _confirmPin.length != _pinLength) {
      return const SizedBox.shrink();
    }
    final ok = _pinsMatch;
    final color = ok ? Colors.green : Colors.red;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: color.commonOpacity(.08),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.commonOpacity(.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 17,
            color: color,
          ),
          6.horizontalSpace,
          Text(
            ok ? 'Passcodes match' : 'Passcodes do not match',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _securityInfo() {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final color = Colors.orange.shade700;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: dark ? Colors.orange.commonOpacity(.08) : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.commonOpacity(.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.security_rounded, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Avoid easy combinations such as 1234, 0000 or 1111.',
              style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(SyncStatus status) {
    final theme = Theme.of(context);
    final syncing = status == SyncStatus.syncing;
    final updated = status == SyncStatus.updated;
    final failed = status == SyncStatus.failed;
    final busy = _isSaving || syncing;
    final enabled = _formComplete && !busy && !updated;

    final text = syncing
        ? 'Updating Panel...'
        : _isSaving
        ? 'Changing Passcode...'
        : updated
        ? 'Passcode Updated'
        : failed
        ? 'Retry Change'
        : 'Change Passcode';

    final icon = updated
        ? Icons.check_circle_rounded
        : failed
        ? Icons.refresh_rounded
        : Icons.lock_reset_rounded;

    final bg = updated
        ? Colors.green.shade600
        : failed
        ? theme.colorScheme.error
        : theme.colorScheme.primary;

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: enabled ? _changePasscode : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: bg,
          disabledBackgroundColor: bg.commonOpacity(.35),
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: busy
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  ),
                  10.horizontalSpace,
                  Text(
                    text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  @override
  void dispose() {
    _currentFocus.removeListener(_rebuild);
    _newFocus.removeListener(_rebuild);
    _confirmFocus.removeListener(_rebuild);
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    _currentFocus.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CustomScaffold(
      title: 'Change Passcode',
      subtitle: widget.siteName,
      centerTitle: false,
      body: BlocConsumer<SyncTimeCubit, SyncTimeState>(
        listener: (context, state) async {
          final status = state.getStatus(widget.simNumber, ConfigType.passcode);
          if (!_changeStarted || _syncResultHandled) return;

          if (status == SyncStatus.updated) {
            if (_pendingNewPasscode == null) return;
            _syncResultHandled = true;

            try {
              await _saveConfirmedPin();
              if (!mounted) return;
              setState(() => _isSaving = false);
              _message('Passcode changed successfully!', error: false);
              _clearInputs();
              _pendingNewPasscode = null;
              _changeStarted = false;
              await Future.delayed(const Duration(milliseconds: 700));
              if (mounted) Navigator.of(context).pop(true);
            } catch (e, stack) {
              debugPrint('Save confirmed passcode error: $e');
              debugPrintStack(stackTrace: stack);
              if (!mounted) return;
              setState(() => _isSaving = false);
              _syncResultHandled = false;
              _message(
                'Panel updated, but local PIN could not be saved.',
                error: true,
              );
            }
          } else if (status == SyncStatus.failed) {
            _syncResultHandled = true;
            if (!mounted) return;
            setState(() => _isSaving = false);
            _message(
              'Sync failed. No response from panel. Please retry.',
              error: true,
            );
          }
        },
        builder: (context, state) {
          final status = state.getStatus(widget.simNumber, ConfigType.passcode);
          final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    16,
                    keyboardOpen ? 8 : 14,
                    16,
                    keyboardOpen ? 24 : 140,
                  ),
                  child: Column(
                    children: [
                      if (!keyboardOpen) ...[_header(), 20.verticalSpace],
                      _infoBox(),
                      15.verticalSpace,
                      _pinSection(
                        title: 'Current Passcode',
                        subtitle: 'Enter your existing PIN',
                        icon: Icons.lock_open_rounded,
                        color: theme.colorScheme.primary,
                        controller: _currentController,
                        focusNode: _currentFocus,
                        visible: _showCurrent,
                        visibilityType: 'current',
                        nextFocus: _newFocus,
                      ),
                      11.verticalSpace,
                      _pinSection(
                        title: 'New Passcode',
                        subtitle: 'Choose your new PIN',
                        icon: Icons.lock_reset_rounded,
                        color: Colors.deepPurple,
                        controller: _newController,
                        focusNode: _newFocus,
                        visible: _showNew,
                        visibilityType: 'new',
                        nextFocus: _confirmFocus,
                      ),
                      11.verticalSpace,
                      _pinSection(
                        title: 'Confirm Passcode',
                        subtitle: 'Re-enter your new PIN',
                        icon: Icons.verified_user_rounded,
                        color: Colors.green,
                        controller: _confirmController,
                        focusNode: _confirmFocus,
                        visible: _showConfirm,
                        visibilityType: 'confirm',
                        nextFocus: null,
                      ),
                      _matchIndicator(),
                      15.verticalSpace,
                      _securityInfo(),
                    ],
                  ),
                ),
              ),
              if (!keyboardOpen)
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 9, 16, 12),
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.commonOpacity(.06),
                          blurRadius: 12,
                          offset: const Offset(0, -3),
                        ),
                      ],
                    ),
                    child: _actionButton(status),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
