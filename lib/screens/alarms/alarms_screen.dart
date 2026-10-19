import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/alarms/models/site_alarm_summary.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/alarms/widgets/alarm_error_view.dart';
import 'package:di_cqur/screens/alarms/widgets/alarm_summary_header_card.dart';
import 'package:di_cqur/screens/alarms/widgets/empty_alarms_view.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_state.dart';
import 'package:di_cqur/screens/alarms/widgets/alarm_devices_card.dart';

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
    return CustomScaffold(
      title: 'Alarm Alerts',
      showBackButton: false,
      body: BlocBuilder<AlarmDevicesCubit, AlarmDevicesState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.errorMessage != null && state.summaries.isEmpty) {
            return AlarmErrorView(errorMessage: state.errorMessage!);
          }

          if (state.summaries.isEmpty) {
            return const EmptyAlarmsView();
          }

          return AppAnimatedListView(
            key: ValueKey(
              'alarms_list_${state.summaries.length}_${state.totalActiveAlarms}_${state.totalActiveSitesCount}',
            ),
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 100),
            itemCount: state.summaries.length + 1,
            animationType: ListAnimationType.slideUp,
            onRefresh: () =>
                context.read<AlarmDevicesCubit>().loadSiteSummaries(),
            separatorBuilder: (context, index) {
              return 14.verticalSpace;
            },
            itemBuilder: (context, index) {
              if (index == 0) {
                return AlarmSummaryHeaderCard(state: state);
              }
              final summary = state.summaries[index - 1];
              return AlarmDevicesCard(
                summary: summary,
                onTap: () => _openSiteAlarmsDetail(summary),
              );
            },
          );
        },
      ),
    );
  }
}
