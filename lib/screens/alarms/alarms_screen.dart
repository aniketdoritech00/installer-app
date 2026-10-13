import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/alarms/models/site_alarm_summary.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_state.dart';
import 'package:di_cqur/screens/alarms_devices/widgets/alarm_devices_card.dart';

class AlarmsScreen extends StatefulWidget {
  const AlarmsScreen({super.key});

  @override
  State<AlarmsScreen> createState() => _AlarmsScreenState();
}

class _AlarmsScreenState extends State<AlarmsScreen> {
  StreamSubscription? _alarmSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AlarmDevicesCubit>().loadSiteSummaries(forceLoading: true);
      }
    });

    _alarmSub = AlarmEventNotifier.onAlarmEvent.listen((_) {
      if (mounted) {
        debugPrint(
          "🔔 [AlarmsScreen] Real-time alarm event received! Reloading site summaries...",
        );
        context.read<AlarmDevicesCubit>().loadSiteSummaries(forceLoading: true);
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _alarmSub?.cancel();
    super.dispose();
  }

  void _openSiteAlarmsDetail(SiteAlarmSummary summary) async {
    await context.pushNamed(
      AppRouteNames.siteAlarmsDetail,
      extra: ScreenArgs(site: summary.site),
    );

    if (mounted) {
      context.read<AlarmDevicesCubit>().loadSiteSummaries(forceLoading: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CustomScaffold(
      title: 'Alarm Alerts',
      showBackButton: false,
      body: BlocBuilder<AlarmDevicesCubit, AlarmDevicesState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.errorMessage != null && state.summaries.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 48,
                    color: colors.error,
                  ),
                  12.verticalSpace,
                  Text(
                    state.errorMessage!,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  16.verticalSpace,
                  ElevatedButton.icon(
                    onPressed: () {
                      context.read<AlarmDevicesCubit>().loadSiteSummaries(
                        forceLoading: true,
                      );
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state.summaries.isEmpty) {
            return _buildEmptyState(context);
          }

          return RefreshIndicator(
            color: colors.primary,
            backgroundColor: colors.surface,
            onRefresh: () =>
                context.read<AlarmDevicesCubit>().loadSiteSummaries(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
              children: [
                _buildSummaryHeader(colors, state),
                16.verticalSpace,
                AppAnimatedListView(
                  key: ValueKey(
                    'alarms_list_${state.summaries.length}_${state.totalActiveAlarms}_${state.totalActiveSitesCount}',
                  ),
                  itemCount: state.summaries.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  animationType: ListAnimationType.slideUp,
                  separatorBuilder: (context, index) => 14.verticalSpace,
                  itemBuilder: (context, index) {
                    final summary = state.summaries[index];
                    return AlarmDevicesCard(
                      summary: summary,
                      onTap: () => _openSiteAlarmsDetail(summary),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryHeader(ColorScheme colors, AlarmDevicesState state) {
    final hasActiveAlarms = state.totalActiveAlarms > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: hasActiveAlarms
            ? colors.errorContainer.commonOpacity(0.2)
            : colors.primaryContainer.commonOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasActiveAlarms
              ? colors.error.commonOpacity(0.4)
              : colors.primary.commonOpacity(0.2),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: hasActiveAlarms
                  ? colors.error.commonOpacity(0.14)
                  : colors.primary.commonOpacity(0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              hasActiveAlarms
                  ? Icons.notifications_active_rounded
                  : Icons.shield_rounded,
              color: hasActiveAlarms ? colors.error : colors.primary,
              size: 24,
            ),
          ),
          14.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasActiveAlarms
                      ? 'EMERGENCY ALERTS ACTIVE'
                      : 'SYSTEM PROTECTED & SECURE',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    letterSpacing: -0.2,
                    color: hasActiveAlarms ? colors.error : colors.primary,
                  ),
                ),
                4.verticalSpace,
                Text(
                  hasActiveAlarms
                      ? '${state.totalActiveAlarms} active alert${state.totalActiveAlarms > 1 ? 's' : ''} across ${state.totalActiveSitesCount} site${state.totalActiveSitesCount > 1 ? 's' : ''}'
                      : '${state.summaries.length} registered device${state.summaries.length > 1 ? 's' : ''} monitored',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          10.horizontalSpace,
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: hasActiveAlarms ? colors.error : Colors.green,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              hasActiveAlarms
                  ? '${state.totalActiveAlarms} ALARM${state.totalActiveAlarms > 1 ? 'S' : ''}'
                  : 'ALL CLEAR',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 10.5,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.green.commonOpacity(0.06),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    color: Colors.green.commonOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.green.commonOpacity(0.1),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.verified_user_rounded,
                    size: 44,
                    color: Colors.green,
                  ),
                ),
              ),
            ),
            32.verticalSpace,
            Text(
              "Your System is Secure",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: Theme.of(context).colorScheme.onSurface,
                letterSpacing: -0.5,
              ),
            ),
            12.verticalSpace,
            Text(
              "No emergency alerts or unauthorized activities detected at this time.",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurfaceVariant.commonOpacity(0.7),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
