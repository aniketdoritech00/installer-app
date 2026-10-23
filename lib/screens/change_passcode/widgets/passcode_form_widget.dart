import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/change_passcode/change_passcode_presentation.dart';

class ChangePasscodeFormWidget extends StatelessWidget {
  final String siteName;

  const ChangePasscodeFormWidget({
    super.key,
    required this.siteName,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    final primaryColor = colors.primary;
    final newPinColor = dark ? Colors.purpleAccent.shade200 : Colors.deepPurple;
    final confirmPinColor = dark ? Colors.tealAccent.shade400 : Colors.teal.shade700;

    return BlocBuilder<ChangePasscodeCubit, ChangePasscodeState>(
      builder: (context, state) {
        final cubit = context.read<ChangePasscodeCubit>();
        return Column(
          children: [
            if (!keyboardOpen) ...[
              PasscodeHeaderWidget(siteName: siteName),
              20.verticalSpace,
            ],
            const PasscodeInfoBoxWidget(),
            16.verticalSpace,
            PasscodePinSectionWidget(
              title: 'Current Passcode',
              subtitle: 'Enter your existing PIN',
              icon: Icons.lock_open_rounded,
              color: primaryColor,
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
            12.verticalSpace,
            PasscodePinSectionWidget(
              title: 'New Passcode',
              subtitle: 'Choose your new PIN',
              icon: Icons.lock_reset_rounded,
              color: newPinColor,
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
              onBackspaceOnEmpty: () =>
                  cubit.handleBackspaceOnEmpty(PasscodeFieldType.newPin),
            ),
            12.verticalSpace,
            PasscodePinSectionWidget(
              title: 'Confirm Passcode',
              subtitle: 'Re-enter your new PIN',
              icon: Icons.verified_user_rounded,
              color: confirmPinColor,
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
              onBackspaceOnEmpty: () =>
                  cubit.handleBackspaceOnEmpty(PasscodeFieldType.confirm),
            ),
            if (state.newPin.length == ChangePasscodeState.pinLength &&
                state.confirmPin.length == ChangePasscodeState.pinLength) ...[
              10.verticalSpace,
              PasscodeMatchIndicatorWidget(isMatch: state.pinsMatch),
            ],
            16.verticalSpace,
            const PasscodeSecurityInfoWidget(),
          ],
        );
      },
    );
  }
}
