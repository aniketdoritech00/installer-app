import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/auth/passcode/cubits/passcode_cubit.dart';
import 'package:di_cqur/screens/auth/passcode/widgets/passcode_dots.dart';
import 'package:di_cqur/screens/auth/passcode/widgets/passcode_header.dart';
import 'package:di_cqur/screens/auth/passcode/widgets/passcode_keypad.dart';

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
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shakeController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 [PasscodeScreen] Resumed - Refreshing passcode");
      final currentCtx = navigatorKey.currentContext;
      if (currentCtx != null && currentCtx.mounted) {
        try {
          currentCtx.read<PasscodeCubit>().loadPasscode(widget.storedPasscode);
        } catch (_) {}
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PasscodeCubit>(
      create: (_) => PasscodeCubit()..loadPasscode(widget.storedPasscode),
      child: _PasscodeView(
        isFirstIn: widget.isFirstIn,
        onSuccess: widget.onSuccess,
        shakeController: _shakeController,
      ),
    );
  }
}

class _PasscodeView extends StatelessWidget {
  final bool isFirstIn;
  final VoidCallback onSuccess;
  final AnimationController shakeController;

  const _PasscodeView({
    required this.isFirstIn,
    required this.onSuccess,
    required this.shakeController,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final size = MediaQuery.sizeOf(context);
    final isSmallScreen = size.height < 700;

    return BlocConsumer<PasscodeCubit, PasscodeState>(
      listenWhen: (prev, curr) =>
          prev.showError != curr.showError || prev.isSuccess != curr.isSuccess,
      listener: (context, state) {
        if (state.showError) {
          shakeController.forward(from: 0);
        }
      },
      builder: (context, state) {
        final cubit = context.read<PasscodeCubit>();

        return Scaffold(
          body: Stack(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.primary.withValues(alpha: 0.12),
                      colors.surfaceContainerLow.withValues(alpha: 0.7),
                      colors.surface,
                    ],
                  ),
                ),
                child: const SizedBox.expand(),
              ),

              Positioned(
                top: -60,
                right: -40,
                child: CommonContainer(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.primary.withValues(alpha: 0.08),
                  ),
                ),
              ),

              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double verticalPadding = isSmallScreen ? 12 : 20;

                    return SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: verticalPadding,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight:
                              constraints.maxHeight - (verticalPadding * 2),
                        ),
                        child: IntrinsicHeight(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (!isFirstIn) 36.verticalSpace,
                                  PasscodeHeader(
                                    shakeController: shakeController,
                                    showError: state.showError,
                                    isLocked: state.isLocked,
                                    isSmallScreen: isSmallScreen,
                                    errorMessage: state.errorMessage,
                                  ),
                                  (isSmallScreen ? 16 : 28).verticalSpace,
                                  PasscodeDots(
                                    enteredPasscode: state.enteredPasscode,
                                    obscurePasscode: state.obscurePasscode,
                                    isLocked: state.isLocked,
                                    onToggleObscure: cubit.toggleObscure,
                                  ),
                                  (isSmallScreen ? 8 : 14).verticalSpace,
                                  SizedBox(
                                    height: 44,
                                    child: Center(
                                      child: PasscodeErrorMessage(
                                        showError: state.showError,
                                        errorMessage: state.errorMessage,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              (isSmallScreen ? 8 : 16).verticalSpace,
                              PasscodeKeypad(
                                enabled: !state.isLoading && !state.isLocked,
                                hasDigits: state.enteredPasscode.isNotEmpty,
                                isSmallScreen: isSmallScreen,
                                onNumberTap: (number) => cubit.onNumberPressed(
                                  number,
                                  onSuccess: onSuccess,
                                ),
                                onDeleteTap: cubit.onDeletePressed,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              if (!isFirstIn)
                Positioned(
                  top: 12,
                  left: 20,
                  child: SafeArea(
                    bottom: false,
                    child: GlassButton.icon(
                      icon: Icons.arrow_back_rounded,
                      onPressed: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          Navigator.of(context).maybePop();
                        }
                      },
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
