import 'package:di_cqur/db/database_helper.dart';
import 'package:di_cqur/db/db_model/create_site_model.dart';
import 'package:di_cqur/repository/user_repo.dart';
import 'package:di_cqur/ui/screens/control_panel/widgets/hold_action_button.dart';
import 'package:di_cqur/ui/screens/control_panel/widgets/site_details_card.dart';
import 'package:di_cqur/ui/screens/control_panel/widgets/touggle_view.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/settings/site_settings_details.dart';
import '../../../cubits/controls/controls_cubit.dart';
import '../../../db/db_model/settings_model/zone_status_check.dart';
import '../../../repository/zone_status_repo.dart';

class ControlScreen extends StatefulWidget {
  final String phoneNo;
  final String deviceName;
  final SiteMasterModel site;

  const ControlScreen({
    super.key,
    required this.phoneNo,
    required this.deviceName,
    required this.site,
  });

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen>
    with TickerProviderStateMixin {
  static const Duration _panicDuration = Duration(seconds: 3);
  static const Duration _resetDuration = Duration(seconds: 3);

  List<ZoneSetting> zones = [];

  Timer? _panicTimer;
  Timer? _resetTimer;

  late final AnimationController _panicController;
  late final AnimationController _resetController;

  late final UserRepository userRepository = UserRepository();
  UserModel? userModel;

  @override
  void initState() {
    super.initState();

    _panicController = AnimationController(
      vsync: this,
      duration: _panicDuration,
    );

    _resetController = AnimationController(
      vsync: this,
      duration: _resetDuration,
    );

    initialLoad();
  }

  Future<void> initialLoad() async {
    context.read<ControlCubit>().loadStatus(phoneNo: widget.phoneNo);
  }

  @override
  void dispose() {
    _panicTimer?.cancel();
    _resetTimer?.cancel();
    _panicController.dispose();
    _resetController.dispose();

    super.dispose();
  }

  Future<void> _handleAuthenticationSuccess(bool value) async {
    if (!mounted) return;
    Navigator.pop(context);
    HapticFeedback.selectionClick();

    if (value) {
      context.read<ControlCubit>().arm(widget.phoneNo);
    } else {
      context.read<ControlCubit>().disarm(widget.phoneNo);
    }

    safePrint('arm command sent for Value => $value');
  }

  Future<void> openZoneSettings() async {
    final result = await showZoneSettingBottomSheet(
      context: context,
      zones: zones,
      phoneNo: widget.phoneNo,
    );

    if (result == null || !mounted) {
      return;
    }

    final repository = ZoneStatusRepository();

    for (final zone in result) {
      await repository.insertZone(zone);
    }

    if (!mounted) return;

    setState(() {
      zones = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return BlocConsumer<ControlCubit, ControlState>(
      listenWhen: (prev, curr) =>
          curr.lastUpdatedPhone ==
          AppPreferences.normalizePhone(widget.phoneNo),
      buildWhen: (prev, curr) =>
          curr.lastUpdatedPhone ==
          AppPreferences.normalizePhone(widget.phoneNo),
      listener: (context, state) {
        if (state.errorMessage == null || state.errorMessage!.trim().isEmpty) {
          return;
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          context.showError(state.errorMessage);
        });
      },
      builder: (context, state) {
        final cubit = context.read<ControlCubit>();
        return CustomScaffold(
          title: 'Control Panel',
          actions: [
            if (AppUtils.isUser)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  tooltip: 'Site Settings',
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.push(
                      context,
                      PageTransition(
                        type: PageTransitionType.rightToLeft,
                        child: SiteSettingsDetails(site: widget.site),
                      ),
                    );
                  },
                  icon: const Icon(Icons.menu_rounded),
                ),
              ),
          ],
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SiteDetailsCard(
                  colors: colors,
                  site: widget.site,
                  deviceName: widget.deviceName,
                  deviceStatus: state.deviceStatus,
                ),
                20.verticalSpace,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPanicButton(),
                    12.horizontalSpace,
                    _buildResetButton(),
                  ],
                ),
                30.verticalSpace,
                _buildSectionHeader('System Controls', colors),
                _buildSystemControls(context, colors, state, cubit),
                30.verticalSpace,
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSystemControls(
    BuildContext context,
    ColorScheme colors,
    ControlState state,
    ControlCubit cubit,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.outlineVariant.commonOpacity(0.55),
          width: 0.2,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.commonOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ToggleView(
        state: state,
        cubit: context.read<ControlCubit>(),
        phoneNo: widget.phoneNo,
        colors: colors,
        onArmDisarm: _handleAuthenticationSuccess,
      ),
    );
  }

  Widget _buildResetButton() {
    return Expanded(
      child: HoldActionButton(
        title: 'Reset',
        idleSubtitle: 'Hold for 3 seconds',
        holdingSubtitle: 'Keep holding',
        sendingTitle: 'Resetting...',
        sendingSubtitle: 'Please wait',
        icon: Icons.restart_alt_rounded,
        color: Theme.of(context).colorScheme.primary,
        onCompleted: () async {
          await context.read<ControlCubit>().reset(widget.phoneNo);

          if (!mounted) return;

          context.showSuccess('System reset successful');
        },
        onError: () {
          context.showError('Failed to reset system.');
        },
      ),
    );
  }

  Widget _buildPanicButton() {
    return Expanded(
      child: HoldActionButton(
        title: 'Panic',
        idleSubtitle: 'Hold for 3 seconds',
        holdingSubtitle: 'Keep holding',
        sendingTitle: 'Sending...',
        sendingSubtitle: 'Please wait',
        icon: Icons.warning_amber_rounded,
        color: Colors.redAccent,
        onCompleted: () async {
          await context.read<ControlCubit>().panic(widget.phoneNo);

          if (!mounted) return;

          await showPanicSuccessDialog(context, widget.deviceName);
        },
        onError: () {
          context.showError('Failed to send panic alert.');
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title, ColorScheme colors) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: colors.onSurfaceVariant.commonOpacity(0.8),
        ),
      ),
    );
  }
}
