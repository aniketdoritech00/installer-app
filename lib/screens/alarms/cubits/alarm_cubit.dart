import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';

part 'alarm_state.dart';

class AlarmCubit extends Cubit<AlarmState> {
  StreamSubscription? _alarmEventSub;

  AlarmCubit() : super(const AlarmState()) {
    _alarmEventSub = AlarmEventNotifier.onAlarmEvent.listen((_) {
      debugPrint("🔄 [AlarmCubit] Real-time alarm event received! Reloading alerts...");
      loadAlerts();
    });
  }

  @override
  Future<void> close() {
    _alarmEventSub?.cancel();
    return super.close();
  }

  /// Load Alerts
  Future<void> loadAlerts({int? id}) async {
    try {
      emit(state.copyWith(isLoading: true));

      final alerts = await AlarmRepository.getAlertsByPhone();
      if (id != null) {
        emit(
          state.copyWith(
            isLoading: false,
            alerts: alerts,
            sendMessages: {},
            isSend: false,
          ),
        );
      } else {
        emit(state.copyWith(isLoading: false, alerts: alerts));
      }
    } catch (e) {
      emit(state.copyWith(isLoading: false, message: "Something went wrong"));
    }
  }

  /// Insert Alert
  Future<void> insertAlert(dynamic body, dynamic phone) async {
    try {
      await AlarmRepository.insertAlert(body, phone);
      await loadAlerts();
    } catch (e) {
      emit(state.copyWith(message: e.toString()));
    }
  }

  /// Insert Alert
  Future<void> deleteAndResetAlert() async {
    try {
      await AlarmRepository.deleteAllAlerts();
      await loadAlerts();
    } catch (e) {
      emit(state.copyWith(message: e.toString()));
    }
  }

  /// Update Alert
  Future<void> updateAlert(String phone, Map<String, dynamic> data) async {
    try {
      await AlarmRepository.updateAlertByPhone(phone, data);
      await loadAlerts();
    } catch (e) {
      emit(state.copyWith(message: e.toString()));
    }
  }

  /// Command Send Status
  Future<void> isCommandSend(int id, DateTime alert) async {
    try {
      await AlarmRepository.acknowledgeAlert(
        alert.toIso8601String(),
        'Request Sent',
      );
      final updatedMessages = Map<int, String>.from(state.sendMessages);
      updatedMessages[id] = "Request Sent";
      debugPrint("Message emmited $updatedMessages");
      emit(state.copyWith(sendMessages: updatedMessages));
    } catch (e) {
      emit(state.copyWith(message: e.toString()));
    }
  }
}
