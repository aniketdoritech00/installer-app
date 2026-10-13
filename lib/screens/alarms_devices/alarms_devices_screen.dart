import 'package:di_cqur/core/services/alarm_handle.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/alarms/widgets/alerts_card_view.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';

class AlarmDevicesScreen extends StatefulWidget {
  final ScreenArgs args;

  const AlarmDevicesScreen({super.key, required this.args});

  SiteMasterModel? get site => args.site;

  @override
  State<AlarmDevicesScreen> createState() => _AlarmDevicesScreenState();
}

class _AlarmDevicesScreenState extends State<AlarmDevicesScreen> {
  StreamSubscription? _alarmSub;

  @override
  void initState() {
    super.initState();
    _loadAlertsForSite();
    _alarmSub = AlarmEventNotifier.onAlarmEvent.listen((_) {
      if (mounted) {
        debugPrint("🔔 [AlarmDevicesScreen] Real-time event detected, reloading site alerts...");
        _loadAlertsForSite();
      }
    });
  }

  void _loadAlertsForSite() {
    context.read<AlarmCubit>().loadAlerts();
    context.read<AlarmDevicesCubit>().loadSiteSummaries(forceLoading: true);
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _alarmSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final site = widget.site;

    final siteName = site?.siteName ?? 'Site Alarms';
    final simNumber = site?.simNumber ?? '';

    return CustomScaffold(
      title: siteName,
      showBackButton: true,
      body: BlocBuilder<AlarmCubit, AlarmState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final siteAlerts = state.alerts.where((alert) {
            if (simNumber.isEmpty) return true;
            final alertClean = AppUtils.cleanPhoneNumber(alert.phoneNumber);
            final siteClean = AppUtils.cleanPhoneNumber(simNumber);
            return alertClean == siteClean ||
                alertClean.contains(siteClean) ||
                siteClean.contains(alertClean);
          }).toList();

          siteAlerts.sort((a, b) {
            final aActive = a.isAcknowledged != 0;
            final bActive = b.isAcknowledged != 0;
            if (aActive != bActive) {
              return aActive ? -1 : 1;
            }
            return b.dateTime.compareTo(a.dateTime);
          });

          final activeCount = siteAlerts
              .where((a) => a.isAcknowledged != 0)
              .length;

          return Column(
            children: [
              _buildSiteHeaderCard(
                colors,
                site,
                activeCount,
                siteAlerts.length,
              ),
              12.verticalSpace,
              Expanded(
                child: siteAlerts.isEmpty
                    ? _buildEmptySiteState(context)
                    : AppAnimatedListView(
                        key: ValueKey('site_alerts_${siteAlerts.length}_$activeCount'),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: siteAlerts.length,
                        animationType: ListAnimationType.slideUp,
                        separatorBuilder: (context, index) => 14.verticalSpace,
                        itemBuilder: (context, index) {
                          final DigitalAlertModel alert = siteAlerts[index];
                          return AlertsCardView(
                            alert: alert,
                            state: state,
                            onTap: () async {
                              final alarmCubit = context.read<AlarmCubit>();
                              await NativeAlarmService.stopActiveAlarm();

                              if (alert.isAcknowledged != 0 &&
                                  !state.sendMessages.containsKey(alert.id)) {
                                sl<PanelCommandService>().reset(
                                  alert.phoneNumber,
                                );
                              }

                              if (alert.id != null &&
                                  alert.isAcknowledged != 0) {
                                await alarmCubit.isCommandSend(
                                  alert.id!,
                                  alert.dateTime,
                                );
                              }

                              if (context.mounted) {
                                context
                                    .read<AlarmDevicesCubit>()
                                    .loadSiteSummaries();
                              }
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSiteHeaderCard(
    ColorScheme colors,
    SiteMasterModel? site,
    int activeCount,
    int totalCount,
  ) {
    final hasActive = activeCount > 0;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: hasActive
            ? colors.errorContainer.commonOpacity(0.2)
            : colors.primaryContainer.commonOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasActive
              ? colors.error.commonOpacity(0.4)
              : colors.primary.commonOpacity(0.2),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          CustomImageLoadWidget(
            imageUrl: AppUtils.isFireGuard(site?.panelType)
                ? AppAssets.fireNgLogo
                : AppAssets.guardNgLogo,
            height: 40,
          ),
          14.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeTextView(
                  site?.siteName ?? 'Site Name',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: colors.onSurface,
                  ),
                ),
                4.verticalSpace,
                Text(
                  'SIM: ${site?.simNumber ?? 'N/A'} • ${site?.panelType ?? 'Guard Panel'}',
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: hasActive ? colors.error : Colors.green,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  hasActive ? '$activeCount ACTIVE' : 'ALL CLEAR',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              6.verticalSpace,
              Text(
                'Total: $totalCount',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySiteState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_rounded,
            size: 56,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          14.verticalSpace,
          Text(
            'No Alerts For This Device',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          6.verticalSpace,
          Text(
            'All clear! No security or digital alerts logged.',
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
