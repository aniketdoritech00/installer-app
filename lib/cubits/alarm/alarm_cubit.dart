
import 'package:di_cqur/utils/app_exports.dart';
import '../../model/alarm_model.dart';
import '../../repository/alarm_repository.dart';
part 'alarm_state.dart';

class AlarmCubit extends Cubit<AlarmState> {
  AlarmCubit() : super(const AlarmState());

  /// Load Alerts
  Future<void> loadAlerts({int? id}) async {
    try {
      emit(state.copyWith(isLoading: true));

      final alerts = await AlarmRepository.getAlertsByPhone();
      if (id!=null) {
        emit(state.copyWith(isLoading: false, alerts: alerts , sendMessages: {} ,isSend: false));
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
        alert.toIso8601String(),'Request Sent'

      );

      final updatedMessages = Map<int, String>.from(state.sendMessages);

      updatedMessages[id] = "Request Sent";
      print("Message emmited ${updatedMessages}");
      emit(state.copyWith(sendMessages: updatedMessages));
    } catch (e) {
      emit(state.copyWith(message: e.toString()));
    }
  }
}

// import 'package:bloc/bloc.dart';
// import '../../model/alarm_model.dart';
// import '../../repository/alarm_repository.dart';
// part 'alarm_state.dart';
//
//
// class AlarmCubit extends Cubit<AlarmState> {
//
//   AlarmCubit() : super(AlarmInitial());
//
//   /// Load Alerts
//   Future<void> loadAlerts() async {
//     try {
//       emit(AlarmLoading());
//
//       final alerts = await AlarmRepository.getAlertsByPhone();
//
//       emit(AlarmLoaded(alerts));
//     } catch (e) {
//       emit(AlarmError("Something went wrong"));
//     }
//   }
//
//   /// Insert Alert
//   Future<void> insertAlert(dynamic body, dynamic phone) async {
//     try {
//       await AlarmRepository.insertAlert(body, phone);
//
//       await loadAlerts();
//     } catch (e) {
//       emit(AlarmError(e.toString()));
//     }
//   }
//
//   /// Update Alert
//   Future<void> updateAlert(String phone, Map<String, dynamic> data) async {
//     try {
//       await AlarmRepository.updateAlertByPhone(phone, data);
//
//       await loadAlerts();
//     } catch (e) {
//       emit(AlarmError(e.toString()));
//     }
//   }
//
//   /// Update Alert
//   Future<void> isCommandSend(String phone, Map<String, dynamic> data) async {
//     try {
//       delAY one second
//
//     } catch (e) {
//       emit(AlarmError(e.toString()));
//     }
//   }
// }
