import 'package:di_cqur/core/helper/alarm_time_mismatch_notifier.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_state.dart';
import 'package:di_cqur/screens/alarms_devices/widgets/alerts_card_view.dart';
import 'package:di_cqur/screens/alarms_devices/widgets/empty_site_alerts_view.dart';
import 'package:di_cqur/screens/alarms_devices/widgets/site_alarm_header_card.dart';
import 'package:di_cqur/screens/control/widgets/time_mismatch_banner.dart';

class AlarmDevicesScreen extends StatefulWidget {
  final ScreenArgs args;

  const AlarmDevicesScreen({super.key, required this.args});

  SiteMasterModel? get site => args.site;

  @override
  State<AlarmDevicesScreen> createState() => _AlarmDevicesScreenState();
}

class _AlarmDevicesScreenState extends State<AlarmDevicesScreen> {
  StreamSubscription<AlarmTimeMismatchEvent?>? _mismatchSub;
  AlarmTimeMismatchEvent? _mismatchEvent;
  int _mismatchLoadVersion = 0;

  @override
  void initState() {
    super.initState();
    _mismatchSub = AlarmTimeMismatchNotifier.onMismatchStream.listen((event) {
      if (!mounted) return;
      _mismatchLoadVersion++;
      setState(() {
        if (event == null ||
            AlarmTimeMismatchNotifier.phonesMatch(
              event.phone,
              widget.site?.simNumber ?? '',
            )) {
          _mismatchEvent = event;
        }
      });
    });
    _loadMismatch();
    _loadData();
  }

  @override
  void dispose() {
    _mismatchSub?.cancel();
    super.dispose();
  }

  Future<void> _loadMismatch() async {
    final phone = widget.site?.simNumber ?? '';
    final loadVersion = _mismatchLoadVersion;
    final mismatch = await AlarmTimeMismatchNotifier.getLatest(phone);
    if (!mounted || loadVersion != _mismatchLoadVersion) return;
    setState(() {
      _mismatchEvent = mismatch;
    });
  }

  void _loadData() {
    final simNumber = widget.site?.simNumber;
    context.read<AlarmDevicesCubit>().loadAlertsForSite(simNumber);
    context.read<AlarmDevicesCubit>().loadSiteSummaries(forceLoading: true);
  }

  @override
  Widget build(BuildContext context) {
    final site = widget.site;
    final siteName = site?.siteName ?? 'Site Alarms';
    final simNumber = site?.simNumber ?? '';

    return CustomScaffold(
      title: siteName,
      showBackButton: true,
      body: BlocBuilder<AlarmDevicesCubit, AlarmDevicesState>(
        builder: (context, state) {
          if (state.isLoading && state.siteAlerts.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          final siteAlerts = state.siteAlerts;
          final activeCount = state.activeAlertsCount;
          return Column(
            children: [
              SiteAlarmHeaderCard(
                site: site,
                activeCount: activeCount,
                totalCount: siteAlerts.length,
              ),
              if (_mismatchEvent != null &&
                  AlarmTimeMismatchNotifier.phonesMatch(
                    _mismatchEvent!.phone,
                    simNumber,
                  )) ...[
                12.verticalSpace,
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TimeMismatchBanner(
                    mismatchEvent: _mismatchEvent!,
                    phoneNo: simNumber,
                    compact: true,
                  ),
                ),
              ],
              5.verticalSpace,
              Expanded(
                child: siteAlerts.isEmpty
                    ? const EmptySiteAlertsView()
                    : AppAnimatedListView(
                        key: ValueKey(
                          'site_alerts_${siteAlerts.length}_$activeCount',
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: siteAlerts.length,
                        animationType: ListAnimationType.slideUp,
                        separatorBuilder: (context, index) => 5.verticalSpace,
                        itemBuilder: (context, index) {
                          final DigitalAlertModel alert = siteAlerts[index];
                          return AlertsCardView(
                            alert: alert,
                            state: context.read<AlarmCubit>().state,
                            onTap: () {
                              context.read<AlarmDevicesCubit>().handleAlertTap(
                                alert: alert,
                                alarmCubit: context.read<AlarmCubit>(),
                                simNumber: simNumber,
                              );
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
}
