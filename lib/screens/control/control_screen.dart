import 'package:di_cqur/core/helper/alarm_time_mismatch_notifier.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/data_sources/local/db/database_helper.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/data/models/settings_model/zone_status_check.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/auth/repositories/user_repo.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/control/widgets/hold_action_button.dart';
import 'package:di_cqur/screens/control/widgets/site_details_card.dart';
import 'package:di_cqur/screens/control/widgets/time_mismatch_banner.dart';
import 'package:di_cqur/screens/control/widgets/toggle_view.dart';
import 'package:di_cqur/screens/control/widgets/zone_fault_status.dart';
import 'package:di_cqur/screens/control/widgets/zone_selection_sheet.dart';
import 'package:di_cqur/screens/zones/repositories/zone_label_repo.dart';
import 'package:di_cqur/screens/zones/repositories/zone_status_repo.dart';

class ControlScreen extends StatefulWidget {
  final ScreenArgs args;

  ControlScreen({
    super.key,
    ScreenArgs? args,
    String? phoneNo,
    String? deviceName,
    SiteMasterModel? site,
  }) : args =
           args ??
           ScreenArgs(
             simNumber: phoneNo,
             phoneNo: phoneNo,
             deviceName: deviceName,
             siteName: deviceName,
             site: site,
           );

  String get phoneNo => args.effectiveSimNumber;

  String get deviceName => args.effectiveDeviceName;

  SiteMasterModel get site => args.effectiveSite;

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const Duration _panicDuration = Duration(seconds: 3);
  static const Duration _resetDuration = Duration(seconds: 3);

  List<ZoneSetting> zones = [];
  List<ZoneMasterModel> _panelZones = [];

  Timer? _panicTimer;
  Timer? _resetTimer;
  StreamSubscription<void>? _alarmSubscription;

  late final AnimationController _panicController;
  late final AnimationController _resetController;
  DeviceStatus? _lastKnownDeviceStatus;
  bool _lastKnownIsHooterOn = false;

  late final UserRepository userRepository = UserRepository();
  UserModel? userModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    AppSingleton.isFireGuard = AppUtils.isFireGuard(widget.site.panelType);
    AppUtils.deviceType(widget.site.panelType);

    _panicController = AnimationController(
      vsync: this,
      duration: _panicDuration,
    );

    _resetController = AnimationController(
      vsync: this,
      duration: _resetDuration,
    );

    initialLoad();
    _alarmSubscription = AlarmEventNotifier.onAlarmEvent.listen((_) {
      _refreshPanelDetails();
    });
  }

  @override
  void didUpdateWidget(covariant ControlScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_phonesMatch(oldWidget.phoneNo, widget.phoneNo)) {
      _lastKnownDeviceStatus = null;
      _lastKnownIsHooterOn = false;
      _refreshPanelDetails();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPanelDetails();
    }
  }

  bool _phonesMatch(String? a, String? b) {
    final normA = AppPreferences.normalizePhone(a ?? '');
    final normB = AppPreferences.normalizePhone(b ?? '');
    if (normA.isNotEmpty && normB.isNotEmpty) {
      return normA == normB;
    }
    return (a ?? '').trim() == (b ?? '').trim();
  }

  bool _hasKnownPanelStatus(DeviceStatus? status) {
    if (status == null) return false;
    final info = AppUtils.getSystemStatusInfo(
      status.systemStatus,
      widget.site.panelType,
      device: status,
    );
    return info.label != 'Unknown' || AppUtils.hasReceivedStatus(status);
  }

  Future<void> initialLoad() async {
    context.read<ControlCubit>().loadStatus(phoneNo: widget.phoneNo);
    await _loadPanelZones();
  }

  Future<void> _refreshPanelDetails() async {
    if (!mounted) return;
    try {
      await AppPreferences.reload();
      await _loadPanelZones();
      if (mounted) {
        await context.read<ControlCubit>().loadStatus(phoneNo: widget.phoneNo);
      }
    } catch (error) {
      debugPrint('[ControlScreen] Failed to refresh panel details: $error');
    }
  }

  Future<void> _loadPanelZones() async {
    final siteId = widget.site.id;
    if (siteId == null) return;

    try {
      final panelZones = await ZoneService().getAllZonesBySiteId(siteId);
      panelZones.sort(
        (first, second) =>
            (first.zoneIndex ?? 0).compareTo(second.zoneIndex ?? 0),
      );
      if (mounted) setState(() => _panelZones = panelZones);
    } catch (error, stackTrace) {
      debugPrint(
        '[ControlScreen] Failed to load zones for site $siteId: '
        '$error\n$stackTrace',
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _alarmSubscription?.cancel();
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
      listenWhen: (prev, curr) => true,
      buildWhen: (prev, curr) => true,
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
        final stateDevice = state.deviceStatus;
        final stateDevicePhone =
            (stateDevice?.phoneNo.trim().isNotEmpty ?? false)
            ? stateDevice!.phoneNo
            : state.lastUpdatedPhone;
        final stateMatchesPanel = _phonesMatch(
          stateDevicePhone,
          widget.phoneNo,
        );
        final incomingHasKnownStatus =
            stateMatchesPanel && _hasKnownPanelStatus(stateDevice);
        if (incomingHasKnownStatus) {
          _lastKnownDeviceStatus = stateDevice;
          _lastKnownIsHooterOn = state.isHooterOn;
        }
        final effectiveDeviceStatus = incomingHasKnownStatus
            ? stateDevice
            : (_lastKnownDeviceStatus ??
                  (stateMatchesPanel ? stateDevice : null));
        final effectiveIsHooterOn = stateMatchesPanel
            ? state.isHooterOn
            : _lastKnownIsHooterOn;

        return CustomScaffold(
          title: 'Control Panel',
          actions: [
            if (AppUtils.isUser)
              IconButton(
                icon: const Icon(Icons.menu_open_rounded),
                tooltip: 'Site Settings',
                onPressed: () async {
                  HapticFeedback.selectionClick();
                  context.pushNamed(
                    AppRouteNames.siteSettings,
                    extra: widget.site,
                  );
                },
              ),
            5.horizontalSpace,
          ],
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (state.timeMismatchEvent != null &&
                    AlarmTimeMismatchNotifier.phonesMatch(
                      state.timeMismatchEvent!.phone,
                      widget.phoneNo,
                    )) ...[
                  TimeMismatchBanner(
                    mismatchEvent: state.timeMismatchEvent!,
                    phoneNo: widget.phoneNo,
                    compact: true,
                  ),
                  20.verticalSpace,
                ],
                SiteDetailsCard(
                  colors: colors,
                  site: widget.site,
                  deviceName: widget.deviceName,
                  deviceStatus: effectiveDeviceStatus,
                ),
                ZoneFaultStatus(
                  zones: _panelZones,
                  hooterStatus: effectiveDeviceStatus?.hooterStatus,
                  isHooterOn: effectiveIsHooterOn,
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
                if (AppSingleton.panelType != PanelType.fireGuard &&
                    !AppUtils.isFireGuard(widget.site.panelType)) ...[
                  _buildSectionHeader('System Controls', colors),
                  _buildSystemControls(context, colors, state, cubit),
                  30.verticalSpace,
                ],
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
    return CommonContainer(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.outlineVariant.commonOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.commonOpacity(0.01),
            blurRadius: 24,
            spreadRadius: 0,
            offset: const Offset(0, 8),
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
          await sl<PanelCommandService>().reset(widget.phoneNo);
        },
        onError: () {
          context.showError('Failed to reset system.');
        },
      ),
    );
  }

  Future<void> _handleFireGuardEmcp() async {
    HoldActionButton.lock('emcp');
    try {
      final selectedZone = await showZoneSelectionSheet(
        context: context,
        site: widget.site,
      );
      if (selectedZone == null || !mounted) return;
      final zone = selectedZone.padLeft(2, '0');
      await sl<PanelCommandService>().alarmEmcp(widget.phoneNo, zone);
    } finally {
      HoldActionButton.unlock('emcp');
    }
  }

  Widget _buildPanicButton() {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bool isFireGuard =
        AppSingleton.panelType == PanelType.fireGuard ||
        AppUtils.isFireGuard(widget.site.panelType);

    if (isFireGuard) {
      return Expanded(
        child: BlocBuilder<CommandCubit, CommandState>(
          builder: (context, state) {
            final activeCommand = state.activeCommand;
            final bool isCommandActive =
                activeCommand != null &&
                (activeCommand.status == CommandStatus.waiting ||
                    activeCommand.status == CommandStatus.queued);

            return ValueListenableBuilder<Object?>(
              valueListenable: HoldActionButton.activeButtonNotifier,
              builder: (context, activeAction, child) {
                final bool isHoldActive = activeAction != null;
                final bool isDisabled = isCommandActive || isHoldActive;

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: isDisabled
                        ? null
                        : () {
                            HapticFeedback.mediumImpact();
                            _handleFireGuardEmcp();
                          },
                    borderRadius: BorderRadius.circular(20),
                    child: Opacity(
                      opacity: isDisabled ? 0.38 : 1.0,
                      child: CommonContainer(
                        height: 148,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: dark
                              ? Colors.redAccent.commonOpacity(0.08)
                              : colors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.redAccent.commonOpacity(0.35),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.redAccent.commonOpacity(0.08),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CommonContainer(
                                width: 58,
                                height: 58,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.redAccent.commonOpacity(0.12),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.redAccent.commonOpacity(0.25),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 26,
                                  color: Colors.redAccent,
                                ),
                              ),
                              10.verticalSpace,
                              Text(
                                'E-MCP',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: colors.onSurface,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              3.verticalSpace,
                              Text(
                                'Tap to select zone',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onSurfaceVariant.commonOpacity(
                                    0.75,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
    }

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
          await sl<PanelCommandService>().panic(widget.phoneNo);
          if (!mounted) return;
          context.showSuccess('Alert sent successfully');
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
      child: Row(
        children: [
          CommonContainer(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          8.horizontalSpace,
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: colors.onSurfaceVariant.commonOpacity(0.85),
            ),
          ),
        ],
      ),
    );
  }
}
