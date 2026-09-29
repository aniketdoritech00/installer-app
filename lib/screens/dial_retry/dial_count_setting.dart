import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/dial_retry/cubit/dial_count_cubit.dart';
import 'package:di_cqur/screens/dial_retry/cubit/dial_count_state.dart';
import 'package:di_cqur/screens/dial_retry/widgets/dial_header_card.dart';
import 'package:di_cqur/screens/dial_retry/widgets/dial_save_button.dart';
import 'package:di_cqur/screens/dial_retry/widgets/dial_setting_card.dart';
import 'package:di_cqur/screens/dial_retry/widgets/dial_summary_box.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';

class DialSettingsPage extends StatelessWidget {
  final ScreenArgs args;

  DialSettingsPage({
    super.key,
    ScreenArgs? args,
    String? siteName,
    String? simNumber,
  }) : args = args ?? ScreenArgs(siteName: siteName, simNumber: simNumber);

  String get siteName => args.effectiveSiteName;
  String get simNumber => args.effectiveSimNumber;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => DialCountCubit()..loadSettings(simNumber),
      child: _DialSettingsView(siteName: siteName, simNumber: simNumber),
    );
  }
}

class _DialSettingsView extends StatefulWidget {
  final String siteName;
  final String simNumber;

  const _DialSettingsView({required this.siteName, required this.simNumber});

  @override
  State<_DialSettingsView> createState() => _DialSettingsViewState();
}

class _DialSettingsViewState extends State<_DialSettingsView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshSyncStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        context.read<DialCountCubit>().loadSettings(widget.simNumber);
        _refreshSyncStatus();
      }
    }
  }

  void _refreshSyncStatus() {
    context.read<SyncTimeCubit>().checkStatus(
      widget.simNumber,
      ConfigType.dialSettings,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return CustomScaffold(
      title: "Dial Settings",
      subtitle: widget.siteName,
      showBackButton: true,
      body: MultiBlocListener(
        listeners: [
          BlocListener<SyncTimeCubit, SyncTimeState>(
            listener: (context, state) {
              final status = state.getStatus(
                widget.simNumber,
                ConfigType.dialSettings,
              );
              if (status == SyncStatus.updated) {
                context.showSuccess('Dial settings updated on panel');
              } else if (status == SyncStatus.failed) {
                context.showError('Sync Failed: No response from panel');
              }
            },
          ),
          BlocListener<DialCountCubit, DialCountState>(
            listener: (context, state) {
              if (state.errorMessage != null) {
                context.showError(state.errorMessage);
              } else if (state.successMessage != null) {
                context.showSuccess(state.successMessage!);
              }
            },
          ),
        ],
        child: BlocBuilder<DialCountCubit, DialCountState>(
          builder: (context, dialState) {
            final syncState = context.watch<SyncTimeCubit>().state;
            final syncStatus = syncState.getStatus(
              widget.simNumber,
              ConfigType.dialSettings,
            );
            final isSyncing =
                syncStatus == SyncStatus.syncing || dialState.isSaving;

            if (dialState.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return RefreshIndicator(
              color: colors.primary,
              onRefresh: () async {
                context.read<DialCountCubit>().loadSettings(widget.simNumber);
                _refreshSyncStatus();
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                children: [
                  DialHeaderCard(
                    siteName: widget.siteName,
                    simNumber: widget.simNumber,
                    syncStatus: syncStatus,
                  ),
                  16.verticalSpace,
                  DialSettingCard(
                    title: "Dial Count",
                    subtitle: "Maximum emergency call attempts to panel users",
                    icon: Icons.add_call,
                    accentColor: colors.primary,
                    currentValue: dialState.dialCount,
                    presetValues: const [1, 2, 3, 5],
                    onDecrement: () =>
                        context.read<DialCountCubit>().decrementDialCount(),
                    onIncrement: () =>
                        context.read<DialCountCubit>().incrementDialCount(),
                    onSelectPreset: (val) =>
                        context.read<DialCountCubit>().setDialCount(val),
                  ),
                  16.verticalSpace,
                  DialSettingCard(
                    title: "Retry Count",
                    subtitle: "Retries for unreachable or unanswered calls",
                    icon: Icons.replay_circle_filled_rounded,
                    accentColor: Colors.orange.shade700,
                    currentValue: dialState.retryCount,
                    presetValues: const [1, 3, 5, 8],
                    onDecrement: () =>
                        context.read<DialCountCubit>().decrementRetryCount(),
                    onIncrement: () =>
                        context.read<DialCountCubit>().incrementRetryCount(),
                    onSelectPreset: (val) =>
                        context.read<DialCountCubit>().setRetryCount(val),
                  ),
                  20.verticalSpace,
                  DialSummaryBox(
                    dialCount: dialState.dialCount,
                    retryCount: dialState.retryCount,
                  ),
                  28.verticalSpace,
                  DialSaveButton(
                    isSyncing: isSyncing,
                    syncStatus: syncStatus,
                    onPressed: () => context.read<DialCountCubit>().saveSettings(
                          simNumber: widget.simNumber,
                          panelCommandService: sl<PanelCommandService>(),
                          syncTimeCubit: context.read<SyncTimeCubit>(),
                        ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
