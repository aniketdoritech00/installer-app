import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/bottom_nav_action_container.dart';
import 'package:di_cqur/screens/sync_time/widgets/current_time_card.dart';
import 'package:di_cqur/screens/sync_time/widgets/last_sync_card.dart';
import 'package:di_cqur/screens/sync_time/widgets/sync_button.dart';
import 'package:di_cqur/screens/sync_time/widgets/sync_illustration.dart';
import 'package:di_cqur/screens/sync_time/widgets/sync_info_card.dart';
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
  Timer? _timer;
  DateTime _currentTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startClock();
    _loadLastSync();
    _refreshSyncStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadLastSync();
      _refreshSyncStatus();
      debugPrint("🚀 [SyncTimeScreen] Resumed - Refreshing status");
    }
  }

  void _refreshSyncStatus() {
    context.read<SyncTimeCubit>().checkStatus(
      widget.simNumber,
      ConfigType.time,
    );
  }

  void _startClock() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _currentTime = DateTime.now();
      });
    });
  }

  void _loadLastSync() {
    context.read<SyncTimeCubit>().loadLastSyncData(widget.simNumber);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _syncTime() async {
    final cubit = context.read<SyncTimeCubit>();
    if (cubit.state.getStatus(widget.simNumber, ConfigType.time) ==
            SyncStatus.syncing ||
        !mounted) {
      return;
    }

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Sync Time',
      message:
          'Are you sure you want to synchronize the device time? This will send an SMS to the panel.',
      okText: 'Sync Now',
      icon: Icons.sync_rounded,
    );
    if (confirmed != true) return;
    try {
      await cubit.performSyncTime(widget.simNumber);
    } catch (error) {
      if (!mounted) return;
      context.showError('Unable to synchronize device time.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CustomScaffold(
      title: 'Sync Time',
      bottomNavigationBar: BlocBuilder<SyncTimeCubit, SyncTimeState>(
        builder: (context, state) {
          final status = state.getStatus(widget.simNumber, ConfigType.time);
          return BottomNavActionContainer(
            child: SyncButton(status: status, onPressed: _syncTime),
          );
        },
      ),
      body: BlocConsumer<SyncTimeCubit, SyncTimeState>(
        listener: (context, state) {
          final status = state.getStatus(widget.simNumber, ConfigType.time);
          if (status == SyncStatus.updated) {
            context.showSuccess('Time synchronized successfully.');
            _loadLastSync();
          } else if (status == SyncStatus.failed) {
            context.showError('Time synchronization failed.');
          }
        },
        builder: (context, state) {
          final status = state.getStatus(widget.simNumber, ConfigType.time);
          final isSyncing = status == SyncStatus.syncing;
          final lastSync = state.getLastSyncData(widget.simNumber);

          return LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth >= 600
                  ? 48.0
                  : 20.0;
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  20,
                  horizontalPadding,
                  32,
                ),
                child: Column(
                  children: [
                    CurrentTimeCard(
                      currentTime: _currentTime,
                      date: SyncTimeCubit.formatDate(_currentTime),
                      time: SyncTimeCubit.formatTime(_currentTime),
                      day: SyncTimeCubit.getDayName(
                        SyncTimeCubit.getDayNumber(_currentTime),
                      ),
                    ),
                    24.verticalSpace,
                    SyncIllustration(
                      color: colors.primary,
                      isSyncing: isSyncing,
                    ),
                    24.verticalSpace,
                    const SyncInfoCard(),
                    if (lastSync != null) ...[
                      24.verticalSpace,
                      LastSyncCard(syncData: lastSync, status: status),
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
