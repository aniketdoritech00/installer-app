import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/ui/screens/alarms/widgets/alerts_card_view.dart';
import 'package:di_cqur/utils/app_exports.dart';
import '../../../cubits/alarm/alarm_cubit.dart';
import '../../../model/alarm_model.dart';

class AlarmsScreen extends StatefulWidget {
  const AlarmsScreen({super.key});

  @override
  State<AlarmsScreen> createState() => _AlarmsScreenState();
}

class _AlarmsScreenState extends State<AlarmsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AlarmCubit>().loadAlerts();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      title: 'Alarm Alerts',
      showBackButton: false,
      actions: [
        // IconButton.outlined(
        //   onPressed: () async {
        //     await context.read<AlarmCubit>().deleteAndResetAlert();
        //   },
        //   icon: const Icon(Icons.delete),
        // ),
      ],

      body: BlocBuilder<AlarmCubit, AlarmState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.message.isNotEmpty) {
            return Center(
              child: Text(
                state.message,
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          if (state.alerts.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 64,
                    color: Colors.grey.commonOpacity(0.5),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "No Alerts Found",
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.only(
              left: 16,
              right: 16,
              top: 10,
              bottom: 150,
            ),
            itemCount: state.alerts.length,
            shrinkWrap: true,
            separatorBuilder: (context, index) => 16.verticalSpace,
            itemBuilder: (context, index) {
              final DigitalAlertModel alert = state.alerts[index];
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: Duration(
                  milliseconds: 400 + (index * 100).clamp(0, 600),
                ),
                curve: Curves.easeOutQuart,
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(0, 30 * (1 - value)),
                    child: Opacity(opacity: value, child: child),
                  );
                },
                child: AlertsCardView(
                  alert: alert,
                  state: state,
                  onTap: () async {
                    if (alert.isAcknowledged != 0 &&
                        !state.sendMessages.containsKey(alert.id)) {
                      context.read<ControlCubit>().reset(alert.phoneNumber);
                    }
                    if (alert.id != null && alert.isAcknowledged != 0) {
                      await context.read<AlarmCubit>().isCommandSend(
                        alert.id!,
                        alert.dateTime,
                      );
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
