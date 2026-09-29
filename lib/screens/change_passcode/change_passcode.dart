import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/change_passcode/change_passcode_presentation.dart';

class ChangePasscodePage extends StatelessWidget {
  final ScreenArgs args;

  ChangePasscodePage({
    super.key,
    ScreenArgs? args,
    String? siteName,
    String? panelPin,
    String? simNumber,
  }) : args =
           args ??
           ScreenArgs(
             siteName: siteName,
             panelPin: panelPin,
             simNumber: simNumber,
           );

  String get siteName => args.effectiveSiteName;

  String get panelPin => args.panelPin ?? '';

  String get simNumber => args.effectiveSimNumber;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ChangePasscodeCubit>()..init(simNumber),
      child: _ChangePasscodeView(
        siteName: siteName,
        panelPin: panelPin,
        simNumber: simNumber,
      ),
    );
  }
}

class _ChangePasscodeView extends StatefulWidget {
  final String siteName;
  final String panelPin;
  final String simNumber;

  const _ChangePasscodeView({
    required this.siteName,
    required this.panelPin,
    required this.simNumber,
  });

  @override
  State<_ChangePasscodeView> createState() => _ChangePasscodeViewState();
}

class _ChangePasscodeViewState extends State<_ChangePasscodeView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 [ChangePasscodePage] Resumed - Refreshing status");
      context.read<ChangePasscodeCubit>().init(widget.simNumber);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CustomScaffold(
      title: 'Change Passcode',
      subtitle: widget.siteName,
      body: BlocConsumer<ChangePasscodeCubit, ChangePasscodeState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) async {
          final cubit = context.read<ChangePasscodeCubit>();
          if (state.status == ChangePasscodeStatus.success) {
            context.showSuccess(
              state.successMessage ?? 'Passcode changed successfully!',
            );
            cubit.clearAllInputs();
            final nav = Navigator.of(context);
            await Future.delayed(const Duration(milliseconds: 700));
            nav.pop(true);
          } else if (state.status == ChangePasscodeStatus.failure) {
            if (state.errorMessage?.toLowerCase().contains(
                      'current passcode',
                    ) ==
                    true ||
                state.errorMessage?.toLowerCase().contains(
                      'current password',
                    ) ==
                    true) {
              cubit.clearCurrentPinInput();
            }
            context.showError(
              state.errorMessage ??
                  'Incorrect current passcode. Please enter the correct current PIN.',
            );
          }
        },
        builder: (context, state) {
          final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
          final cubit = context.read<ChangePasscodeCubit>();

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
                      if (!keyboardOpen) ...[
                        PasscodeHeaderWidget(siteName: widget.siteName),
                        20.verticalSpace,
                      ],
                      const PasscodeInfoBoxWidget(),
                      15.verticalSpace,
                      PasscodePinSectionWidget(
                        title: 'Current Passcode',
                        subtitle: 'Enter your existing PIN',
                        icon: Icons.lock_open_rounded,
                        color: theme.colorScheme.primary,
                        controller: cubit.currentController,
                        focusNode: cubit.currentFocus,
                        visible: state.showCurrent,
                        onToggleVisibility: () =>
                            cubit.toggleVisibility(PasscodeFieldType.current),
                        nextFocus: cubit.newFocus,
                        isSaving: state.isSaving,
                        activeIndex: cubit.getActiveIndex(
                          PasscodeFieldType.current,
                        ),
                        onSelectBox: (idx) =>
                            cubit.selectPinBox(PasscodeFieldType.current, idx),
                        onChanged: (_) =>
                            cubit.handlePinChanged(PasscodeFieldType.current),
                        onSubmitted: (_) =>
                            cubit.handleSubmitted(PasscodeFieldType.current),
                      ),
                      11.verticalSpace,
                      PasscodePinSectionWidget(
                        title: 'New Passcode',
                        subtitle: 'Choose your new PIN',
                        icon: Icons.lock_reset_rounded,
                        color: Colors.deepPurple,
                        controller: cubit.newController,
                        focusNode: cubit.newFocus,
                        visible: state.showNew,
                        onToggleVisibility: () =>
                            cubit.toggleVisibility(PasscodeFieldType.newPin),
                        nextFocus: cubit.confirmFocus,
                        isSaving: state.isSaving,
                        activeIndex: cubit.getActiveIndex(
                          PasscodeFieldType.newPin,
                        ),
                        onSelectBox: (idx) =>
                            cubit.selectPinBox(PasscodeFieldType.newPin, idx),
                        onChanged: (_) =>
                            cubit.handlePinChanged(PasscodeFieldType.newPin),
                        onSubmitted: (_) =>
                            cubit.handleSubmitted(PasscodeFieldType.newPin),
                      ),
                      11.verticalSpace,
                      PasscodePinSectionWidget(
                        title: 'Confirm Passcode',
                        subtitle: 'Re-enter your new PIN',
                        icon: Icons.verified_user_rounded,
                        color: Colors.green,
                        controller: cubit.confirmController,
                        focusNode: cubit.confirmFocus,
                        visible: state.showConfirm,
                        onToggleVisibility: () =>
                            cubit.toggleVisibility(PasscodeFieldType.confirm),
                        nextFocus: null,
                        isSaving: state.isSaving,
                        activeIndex: cubit.getActiveIndex(
                          PasscodeFieldType.confirm,
                        ),
                        onSelectBox: (idx) =>
                            cubit.selectPinBox(PasscodeFieldType.confirm, idx),
                        onChanged: (_) =>
                            cubit.handlePinChanged(PasscodeFieldType.confirm),
                        onSubmitted: (_) =>
                            cubit.handleSubmitted(PasscodeFieldType.confirm),
                      ),
                      if (state.newPin.length ==
                              ChangePasscodeState.pinLength &&
                          state.confirmPin.length ==
                              ChangePasscodeState.pinLength)
                        PasscodeMatchIndicatorWidget(isMatch: state.pinsMatch),
                      15.verticalSpace,
                      const PasscodeSecurityInfoWidget(),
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
                    child: _actionButton(context, state),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _actionButton(BuildContext context, ChangePasscodeState state) {
    final theme = Theme.of(context);
    final syncing = state.status == ChangePasscodeStatus.syncing;
    final verifying = state.status == ChangePasscodeStatus.verifying;
    final sending = state.status == ChangePasscodeStatus.sending;
    final updated = state.status == ChangePasscodeStatus.success;
    final failed = state.status == ChangePasscodeStatus.failure;
    final busy = state.isSaving;
    final enabled = !busy && !updated;

    final text = syncing
        ? 'Updating Panel...'
        : verifying
        ? 'Verifying PIN...'
        : sending
        ? 'Sending Command...'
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

    return AppButton(
      text: text,
      onPressed: enabled
          ? () {
              FocusManager.instance.primaryFocus?.unfocus();
              context.read<ChangePasscodeCubit>().submitPasscodeChange(
                simNumber: widget.simNumber,
                defaultPin: widget.panelPin,
              );
            }
          : null,
      isLoading: busy,
      backgroundColor: bg,
      height: 54,
      borderRadius: 16,
      icon: busy ? null : icon,
    );
  }
}
