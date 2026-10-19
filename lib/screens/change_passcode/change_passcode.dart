import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/bottom_nav_action_container.dart';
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
    return CustomScaffold(
      title: 'Change Passcode',
      subtitle: widget.siteName,
      bottomNavigationBar: Builder(
        builder: (context) {
          final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
          if (keyboardOpen) return const SizedBox.shrink();

          return BottomNavActionContainer(
            child: ChangePasscodeActionButton(
              simNumber: widget.simNumber,
              panelPin: widget.panelPin,
            ),
          );
        },
      ),
      body: BlocListener<ChangePasscodeCubit, ChangePasscodeState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) async {
          if (state.status == ChangePasscodeStatus.success) {
            context.showSuccess(
              state.successMessage ?? 'Passcode changed successfully!',
            );
            final nav = Navigator.of(context);
            await Future.delayed(const Duration(milliseconds: 700));
            nav.pop(true);
          } else if (state.status == ChangePasscodeStatus.failure) {
            context.showError(
              state.errorMessage ??
                  'Incorrect current passcode. Please enter the correct current PIN.',
            );
          }
        },
        child: Builder(
          builder: (context) {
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
                    child: ChangePasscodeFormWidget(siteName: widget.siteName),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
