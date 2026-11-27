import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/bottom_nav_action_container.dart';
import 'package:di_cqur/screens/sync_time/widgets/last_sync_card.dart';
import 'package:di_cqur/screens/sync_time/widgets/sync_button.dart';
import 'package:di_cqur/screens/sync_time/widgets/sync_illustration.dart';
import 'package:di_cqur/screens/sync_time/widgets/time_metrics_card.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';

class SyncTimeScreen extends StatefulWidget {
  final ScreenArgs args;

  SyncTimeScreen({super.key, ScreenArgs? args, String? simNumber})
    : args = args ?? ScreenArgs(simNumber: simNumber);

  String get simNumber => args.effectiveSimNumber;

  @override
  State<SyncTimeScreen> createState() => _SyncTimeScreenState();
}

class _SyncTimeScreenState extends State<SyncTimeScreen>
    with WidgetsBindingObserver {
  late final SyncTimeCubit _syncTimeCubit = context.read<SyncTimeCubit>();
  bool _panelFailureMessageShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncTimeCubit.startClock();
    _loadInitialData();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncTimeCubit.onResumed(widget.simNumber);
    }
  }

  void _loadInitialData() {
    _syncTimeCubit.loadTrustedTime();
    _syncTimeCubit.loadLastSyncData(widget.simNumber);
    _syncTimeCubit.checkStatus(widget.simNumber, ConfigType.time);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _syncTimeCubit.stopClock();
    super.dispose();
  }

  Future<void> _syncPanelTime() async {
    final cubit = context.read<SyncTimeCubit>();
    if (cubit.state.getStatus(widget.simNumber, ConfigType.time) ==
            SyncStatus.syncing ||
        !mounted) {
      return;
    }

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Sync Time with Panel',
      message:
          'Are you sure you want to synchronize the device time with the security panel? This will send an SMS command.',
      okText: 'Sync Now',
      icon: Icons.sync_rounded,
    );
    if (confirmed != true) return;
    _panelFailureMessageShown = false;
    try {
      await cubit.performSyncTime(widget.simNumber);
    } catch (error) {
      if (!mounted) return;
      context.showError('Unable to synchronize time with panel.');
    }
  }

  Future<void> _syncNtpTime() async {
    await context.read<SyncTimeCubit>().synchronizeNtpTime();
    if (!mounted) return;
    final state = context.read<SyncTimeCubit>().state;
    if (state.ntpError == null) {
      context.showSuccess('Time synchronized via online successfully.');
    } else {
      context.showError('Time Sync failed: ${state.ntpError}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CustomScaffold(
      title: 'Time & Sync',
      bottomNavigationBar: BlocBuilder<SyncTimeCubit, SyncTimeState>(
        builder: (context, state) {
          final panelStatus = state.getStatus(
            widget.simNumber,
            ConfigType.time,
          );
          return BottomNavActionContainer(
            child: SyncButton(status: panelStatus, onPressed: _syncPanelTime),
          );
        },
      ),
      body: BlocConsumer<SyncTimeCubit, SyncTimeState>(
        listenWhen: (previous, current) {
          final previousStatus = previous.getStatus(
            widget.simNumber,
            ConfigType.time,
          );
          final currentStatus = current.getStatus(
            widget.simNumber,
            ConfigType.time,
          );
          return previousStatus != currentStatus &&
              (currentStatus == SyncStatus.updated ||
                  currentStatus == SyncStatus.failed);
        },
        listener: (context, state) {
          final panelStatus = state.getStatus(
            widget.simNumber,
            ConfigType.time,
          );
          if (panelStatus == SyncStatus.updated) {
            context.showSuccess('Time synchronized with panel successfully.');
            context.read<SyncTimeCubit>().loadLastSyncData(widget.simNumber);
          } else if (panelStatus == SyncStatus.failed &&
              !_panelFailureMessageShown) {
            _panelFailureMessageShown = true;
            context.showError('Panel time synchronization failed.');
          }
        },
        builder: (context, state) {
          final panelStatus = state.getStatus(
            widget.simNumber,
            ConfigType.time,
          );
          final isSyncing = panelStatus == SyncStatus.syncing;
          final lastSync = state.getLastSyncData(widget.simNumber);
          final trustedResult = state.trustedTimeResult;
          final currentTime = state.currentTime;

          return LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth >= 600
                  ? 48.0
                  : 20.0;
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  20,
                  horizontalPadding,
                  32,
                ),
                child: Column(
                  children: [
                    20.verticalSpace,
                    SyncIllustration(
                      color: colors.primary,
                      isSyncing: isSyncing,
                    ),
                    24.verticalSpace,
                    TimeMetricsCard(
                      trustedResult: trustedResult,
                      currentTime: currentTime,
                      isSyncing: state.isSyncingNtp,
                      onSync: _syncNtpTime,
                    ),
                    if (lastSync != null) ...[
                      24.verticalSpace,
                      LastSyncCard(syncData: lastSync, status: panelStatus),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
