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
