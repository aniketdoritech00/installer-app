import 'package:di_cqur/core/preferences/passcode_prefs.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';

part 'change_passcode_state.dart';

class ChangePasscodeCubit extends Cubit<ChangePasscodeState> {
  static const int pinLength = ChangePasscodeState.pinLength;

  final SiteRepository _repository;
  final PanelCommandService _commandService;
  final SyncTimeCubit _syncTimeCubit;
  StreamSubscription<SyncTimeState>? _syncSubscription;
  String? _simNumber;

  final TextEditingController currentController = TextEditingController();
  final TextEditingController newController = TextEditingController();
  final TextEditingController confirmController = TextEditingController();

  final FocusNode currentFocus = FocusNode();
  final FocusNode newFocus = FocusNode();
  final FocusNode confirmFocus = FocusNode();

  int currentActiveIndex = 0;
  int newActiveIndex = 0;
  int confirmActiveIndex = 0;

  int _currentLastLength = 0;
  int _newLastLength = 0;
  int _confirmLastLength = 0;

  ChangePasscodeCubit({
    SiteRepository? repository,
    PanelCommandService? commandService,
    SyncTimeCubit? syncTimeCubit,
  }) : _repository = repository ?? SiteRepository(),
       _commandService = commandService ?? sl<PanelCommandService>(),
       _syncTimeCubit = syncTimeCubit ?? sl<SyncTimeCubit>(),
       super(ChangePasscodeState.initial()) {
    currentFocus.addListener(_notify);
    newFocus.addListener(_notify);
    confirmFocus.addListener(_notify);
  }

  void _notify() {
    if (!isClosed) {
      emit(
        state.copyWith(status: ChangePasscodeStatus.initial, clearError: true),
      );
    }
  }

  void init(String simNumber) {
    _simNumber = simNumber;
    _listenToSync();
    _syncTimeCubit.checkStatus(simNumber, ConfigType.passcode);
  }

  TextEditingController controllerFor(PasscodeFieldType type) {
    switch (type) {
      case PasscodeFieldType.current:
        return currentController;
      case PasscodeFieldType.newPin:
        return newController;
      case PasscodeFieldType.confirm:
        return confirmController;
    }
  }

  FocusNode focusNodeFor(PasscodeFieldType type) {
    switch (type) {
      case PasscodeFieldType.current:
        return currentFocus;
      case PasscodeFieldType.newPin:
        return newFocus;
      case PasscodeFieldType.confirm:
        return confirmFocus;
    }
  }

  FocusNode? nextFocusNodeFor(PasscodeFieldType type) {
    switch (type) {
      case PasscodeFieldType.current:
        return newFocus;
      case PasscodeFieldType.newPin:
        return confirmFocus;
      case PasscodeFieldType.confirm:
        return null;
    }
  }

  int getActiveIndex(PasscodeFieldType type) {
    switch (type) {
      case PasscodeFieldType.current:
        return currentActiveIndex;
      case PasscodeFieldType.newPin:
        return newActiveIndex;
      case PasscodeFieldType.confirm:
        return confirmActiveIndex;
    }
  }

  void setActiveIndex(PasscodeFieldType type, int index) {
    final safe = index.clamp(0, pinLength - 1);
    switch (type) {
      case PasscodeFieldType.current:
        currentActiveIndex = safe;
        currentFocus.requestFocus();
        break;
      case PasscodeFieldType.newPin:
        newActiveIndex = safe;
        newFocus.requestFocus();
        break;
      case PasscodeFieldType.confirm:
        confirmActiveIndex = safe;
        confirmFocus.requestFocus();
        break;
    }
    _notify();
  }

  int _getLastLength(PasscodeFieldType type) {
    switch (type) {
      case PasscodeFieldType.current:
        return _currentLastLength;
      case PasscodeFieldType.newPin:
        return _newLastLength;
      case PasscodeFieldType.confirm:
        return _confirmLastLength;
    }
  }

  void _saveLastLength(PasscodeFieldType type, int length) {
    switch (type) {
      case PasscodeFieldType.current:
        _currentLastLength = length;
        break;
      case PasscodeFieldType.newPin:
        _newLastLength = length;
        break;
      case PasscodeFieldType.confirm:
        _confirmLastLength = length;
        break;
    }
  }

  void selectPinBox(PasscodeFieldType type, int index) {
    final controller = controllerFor(type);
    final focus = focusNodeFor(type);

    final length = controller.text.length;
    final safeIndex = index.clamp(0, pinLength - 1);

    setActiveIndex(type, safeIndex);

    if (!focus.hasFocus) {
      focus.requestFocus();
    }

    if (length == 0) {
      controller.selection = const TextSelection.collapsed(offset: 0);
    } else if (safeIndex <= length) {
      controller.selection = TextSelection.collapsed(offset: safeIndex);
    } else {
      controller.selection = TextSelection.collapsed(offset: length);
    }
  }

  void handlePinChanged(PasscodeFieldType type) {
    final controller = controllerFor(type);
    final node = focusNodeFor(type);
    final nextNode = nextFocusNodeFor(type);

    final oldLength = _getLastLength(type);
    final newLength = controller.text.length;
    final selection = controller.selection;
    final cursor = selection.isValid
        ? selection.baseOffset.clamp(0, newLength)
        : newLength;

    _saveLastLength(type, newLength);

    final text = controller.text.trim();
    switch (type) {
      case PasscodeFieldType.current:
        emit(
          state.copyWith(
            status: ChangePasscodeStatus.initial,
            currentPin: text,
            clearError: true,
          ),
        );
        break;
      case PasscodeFieldType.newPin:
        emit(
          state.copyWith(
            status: ChangePasscodeStatus.initial,
            newPin: text,
            clearError: true,
          ),
        );
        break;
      case PasscodeFieldType.confirm:
        emit(
          state.copyWith(
            status: ChangePasscodeStatus.initial,
            confirmPin: text,
            clearError: true,
          ),
        );
        break;
    }

    if (newLength < oldLength) {
      setActiveIndex(type, cursor.clamp(0, pinLength - 1));
      return;
    }

    if (oldLength == pinLength && newLength == pinLength) {
      setActiveIndex(type, (cursor - 1).clamp(0, pinLength - 1));
      return;
    }

    if (newLength < pinLength) {
      setActiveIndex(type, newLength);
      return;
    }

    if (nextNode != null) {
      Future.delayed(const Duration(milliseconds: 80), () {
        if (isClosed) return;
        final nextType = type == PasscodeFieldType.current
            ? PasscodeFieldType.newPin
            : PasscodeFieldType.confirm;
        setActiveIndex(nextType, 0);
        controllerFor(nextType).selection = const TextSelection.collapsed(
          offset: 0,
        );
      });
    } else {
      setActiveIndex(type, pinLength - 1);
      node.unfocus();
    }
  }

  void handleSubmitted(PasscodeFieldType type) {
    final node = focusNodeFor(type);
    final nextNode = nextFocusNodeFor(type);

    if (nextNode != null) {
      final nextType = type == PasscodeFieldType.current
          ? PasscodeFieldType.newPin
          : PasscodeFieldType.confirm;
      setActiveIndex(nextType, 0);
      controllerFor(nextType).selection = const TextSelection.collapsed(
        offset: 0,
      );
    } else {
      setActiveIndex(type, pinLength - 1);
      node.unfocus();
    }
  }

  void toggleVisibility(PasscodeFieldType type) {
    switch (type) {
      case PasscodeFieldType.current:
        emit(state.copyWith(showCurrent: !state.showCurrent));
        break;
      case PasscodeFieldType.newPin:
        emit(state.copyWith(showNew: !state.showNew));
        break;
      case PasscodeFieldType.confirm:
        emit(state.copyWith(showConfirm: !state.showConfirm));
        break;
    }
  }

  void clearCurrentPinInput() {
    currentController.clear();
    _currentLastLength = 0;
    currentActiveIndex = 0;
    currentFocus.requestFocus();
    emit(state.copyWith(currentPin: '', clearError: true));
  }

  void clearAllInputs() {
    currentController.clear();
    newController.clear();
    confirmController.clear();

    _currentLastLength = 0;
    _newLastLength = 0;
    _confirmLastLength = 0;

    currentActiveIndex = 0;
    newActiveIndex = 0;
    confirmActiveIndex = 0;

    FocusManager.instance.primaryFocus?.unfocus();
    emit(
      state.copyWith(
        currentPin: '',
        newPin: '',
        confirmPin: '',
        showCurrent: false,
        showNew: false,
        showConfirm: false,
        clearError: true,
      ),
    );
  }

  void _listenToSync() {
    _syncSubscription?.cancel();
    _syncSubscription = _syncTimeCubit.stream.listen((syncState) async {
      if (_simNumber == null) return;
      if (state.status != ChangePasscodeStatus.syncing) return;

      final syncStatus = syncState.getStatus(_simNumber!, ConfigType.passcode);

      if (syncStatus == SyncStatus.updated) {
        final pin = state.pendingNewPasscode;
        if (pin != null && pin.isNotEmpty) {
          try {
            await _repository.updatePanelPinBySim(_simNumber!, pin);
            await PasscodeService().savePasscode(_simNumber!, pin);
            emit(
              state.copyWith(
                status: ChangePasscodeStatus.success,
                successMessage: 'Passcode changed successfully!',
              ),
            );
          } catch (e, stack) {
            debugPrint('Save confirmed passcode error: $e');
            debugPrintStack(stackTrace: stack);
            emit(
              state.copyWith(
                status: ChangePasscodeStatus.failure,
                errorMessage:
                    'Panel updated, but local PIN could not be saved.',
              ),
            );
          }
        }
      } else if (syncStatus == SyncStatus.failed) {
        emit(
          state.copyWith(
            status: ChangePasscodeStatus.failure,
            errorMessage: 'Sync failed. No response from panel. Please retry.',
          ),
        );
      }
    });
  }

  Future<bool> verifyCurrentPin({
    required String simNumber,
    required String currentPin,
    required String defaultPin,
  }) async {
    try {
      await AppPreferences.reload();
      final site = await _repository.getByPhone(simNumber);
      final saved = site?.panelPin;
      if (saved == null || saved.isEmpty) {
        return currentPin == defaultPin;
      }
      return saved == currentPin;
    } catch (e, stack) {
      debugPrint('Verify passcode error: $e');
      debugPrintStack(stackTrace: stack);
      return false;
    }
  }

  Future<void> submitPasscodeChange({
    required String simNumber,
    required String defaultPin,
  }) async {
    if (state.isSaving) return;

    final validationError = state.validate();
    if (validationError != null) {
      emit(
        state.copyWith(
          status: ChangePasscodeStatus.failure,
          errorMessage: validationError,
        ),
      );
      return;
    }

    _simNumber = simNumber;
    emit(
      state.copyWith(status: ChangePasscodeStatus.verifying, clearError: true),
    );

    try {
      final verified = await verifyCurrentPin(
        simNumber: simNumber,
        currentPin: state.currentPin,
        defaultPin: defaultPin,
      );

      if (!verified) {
        emit(
          state.copyWith(
            status: ChangePasscodeStatus.failure,
            errorMessage:
                'Incorrect current passcode. Please enter the correct current PIN.',
            currentPin: '',
          ),
        );
        return;
      }

      final newPin = state.newPin;
      emit(
        state.copyWith(
          status: ChangePasscodeStatus.sending,
          pendingNewPasscode: newPin,
        ),
      );

      await AppPreferences.setPendingPasscode(simNumber, newPin);

      _syncTimeCubit.startSync(simNumber, ConfigType.passcode);

      await _commandService.changePasscode(simNumber, newPin);

      emit(
        state.copyWith(
          status: ChangePasscodeStatus.syncing,
          pendingNewPasscode: newPin,
        ),
      );
    } catch (e, stack) {
      debugPrint('Change passcode error: $e');
      debugPrintStack(stackTrace: stack);
      emit(
        state.copyWith(
          status: ChangePasscodeStatus.failure,
          errorMessage:
              'Failed to change passcode: ${e.toString().replaceAll("Exception: ", "")}',
        ),
      );
    }
  }

  void reset() {
    emit(ChangePasscodeState.initial());
  }

  @override
  Future<void> close() {
    _syncSubscription?.cancel();
    currentFocus.removeListener(_notify);
    newFocus.removeListener(_notify);
    confirmFocus.removeListener(_notify);
    currentController.dispose();
    newController.dispose();
    confirmController.dispose();
    currentFocus.dispose();
    newFocus.dispose();
    confirmFocus.dispose();
    return super.close();
  }
}
