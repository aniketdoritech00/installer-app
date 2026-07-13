import 'dart:isolate';
import 'dart:ui';

import 'package:avatar_glow/avatar_glow.dart';
import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/alarm/alarm_cubit.dart';
import '../databaseExport.dart';
import '../db/db_model/settings_model/zoneMasterModel.dart';
import '../model/alarm_model.dart';
import '../repository/alarm_repository.dart';
import '../repository/site_repo.dart';
import '../service/alarm_vibration_ring.dart';

class Alarms extends StatefulWidget {
  const Alarms({super.key});

  @override
  State<Alarms> createState() => _AlarmsState();
}

class _AlarmsState extends State<Alarms> {
  @override
  void initState() {
    super.initState();
    // AlarmRepository.deleteAllAlerts();
    context.read<AlarmCubit>().loadAlerts();
    // WidgetsBinding.instance.addPostFrameCallback((_) async {
    //   final SendPort? sendPort = IsolateNameServer.lookupPortByName(
    //     'alarm_control_port',
    //   );
    //
    //   if (sendPort != null) {
    //     // This sends the signal to the background isolate where the music is actually playing
    //     sendPort.send("STOP");
    //   } else {
    //     // If the port isn't found, just call the local stop as a fallback
    //     AlarmSoundService.stopAlarm();
    //   }
    // });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text("Alarm Alerts"),
        centerTitle: true,
        // actions: [
        //   IconButton(
        //     onPressed: () {
        //       Navigator.push(
        //         context,
        //         MaterialPageRoute(builder: (_) => ExportDatabasePage()),
        //       );
        //     },
        //     icon: Icon(Icons.abc),
        //   ),
        // ],
      ),

      body: BlocBuilder<AlarmCubit, AlarmState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.message.isNotEmpty) {
            return Center(child: Text(state.message));
          }

          if (state.alerts.isEmpty) {
            return const Center(child: Text("No Alerts Found"));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: state.alerts.length,
            itemBuilder: (context, index) {
              final DigitalAlertModel alert = state.alerts[index];
              final key = "${alert.phoneNumber}_${alert.dateTime}";
              print(alert.dateTime);
              //  _animateMap.putIfAbsent(key, () => true);
              return GestureDetector(
                onTap: () async {
                  // await AlarmRepository.acknowledgeAlert(
                  //   alert.dateTime.toIso8601String(),
                  // );
                  if (alert.isAcknowledged != 0 &&
                      !state.sendMessages.containsKey(alert.id)) {
                    context.read<ControlCubit>().reset(alert.phoneNumber);
                  }
                  if (alert.id != null && alert.isAcknowledged != 0) {
                    print("alert.id != null${alert.id}");
                    await context.read<AlarmCubit>().isCommandSend(
                      alert.id!,
                      alert.dateTime,
                    );
                  }
                  // AlarmSoundService.stopAlarm();
                },
                child: _alertCard(alert, key, state),
              );
              //_alertCard(alert);
            },
          );
        },

        // return const SizedBox();
        // },
      ),
    );
  }

  // Widget _alertCard(DigitalAlertModel alert, String cardKey) {
  Widget _alertCard(
    DigitalAlertModel alert,
    String cardKey,
    AlarmState state,

    //List<ZoneMasterModel> zones,
  ) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final isActiveAlert = alert.isAcknowledged == 1;
    return Container(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.10),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: theme.dividerColor.withOpacity(.4), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            Positioned(
              bottom: 20,
              right: 30,
              child: AvatarGlow(
                startDelay: const Duration(milliseconds: 0),
                glowColor: Colors.red,
                //endRadius: 90,
                glowShape: BoxShape.circle,
                animate: isActiveAlert,
                //_animateMap[cardKey] ?? false,
                duration: const Duration(milliseconds: 2000),
                curve: Curves.fastOutSlowIn,
                child: Material(
                  elevation: 8,
                  shape: const CircleBorder(),
                  color: Colors.transparent,
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: isActiveAlert ? Colors.red : Colors.green,
                    child: const Icon(
                      Icons.notifications_active,
                      size: 40,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// ALERT TYPE
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "ALERT", //alert.alertType,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        letterSpacing: 2,
                        color: Colors.red,
                      ),
                    ),
                    //if (state.sendMessages.containsKey(alert.id))
                    Text(
                      state.sendMessages[alert.id] ?? alert.isRequestReset,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: theme.shadowColor.withOpacity(0.10),
                            blurRadius: 20,
                            offset: const Offset(0, 5),
                          ),
                        ],
                        border: Border.all(
                          color: theme.dividerColor.withOpacity(.4),
                          width: 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(
                          _formatDate(alert.dateTime),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FutureBuilder<String?>(
                  future: SiteRepository.getDeviceNameByPhone(
                    alert.phoneNumber,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Text(
                        "Device: Loading...",
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      );
                    }

                    if (snapshot.hasError) {
                      return const Text(
                        "Device: Error",
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      );
                    }

                    final deviceName = snapshot.data;

                    return Text(
                      "Site: ${deviceName ?? alert.phoneNumber}", // fallback
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        letterSpacing: 2,
                        color: isActiveAlert ? Colors.red : Colors.green,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),

                /// OPERATOR
                Row(
                  children: [
                    Icon(Icons.person, color: primaryColor, size: 16),
                    const SizedBox(width: 6),
                    Text("Operator: ${alert.operator}"),
                  ],
                ),

                const SizedBox(height: 6),

                /// EVENT TYPE
                Row(
                  children: [
                    Icon(Icons.warning, color: primaryColor, size: 16),
                    const SizedBox(width: 6),
                    Text("Event: ${alert.eventType}"),
                  ],
                ),

                const SizedBox(height: 6),

                /// MESSAGE
                Row(
                  children: [
                    Icon(Icons.message, color: primaryColor, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        alert.message,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),

                // const SizedBox(height: 6),
                //
                // /// PHONE NUMBER
                // Text(
                //   "Device: ${alert.phoneNumber}",
                //   style: const TextStyle(fontSize: 12, color: Colors.grey),
                // ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return "${dt.day.toString().padLeft(2, '0')}-"
        "${dt.month.toString().padLeft(2, '0')}-"
        "${dt.year} "
        "${dt.hour.toString().padLeft(2, '0')}:"
        "${dt.minute.toString().padLeft(2, '0')}";
  }

  // String _formatDate(DateTime dt) {
  //   return "${dt.day}-${dt.month}-${dt.year}  ${dt.hour}:${dt.minute}";
  // }
}
