part of 'alarm_cubit.dart';

class AlarmState extends Equatable {
  final bool isLoading;
  final List<DigitalAlertModel> alerts;
  final String message;
  // New variables
  final bool isSend;
  final Map<int,String> sendMessages;

  const AlarmState({
    this.isLoading = false,
    this.alerts = const [],
    this.message = "",
    // default values
    this.isSend = false,
    this.sendMessages = const {},
  });

  AlarmState copyWith({
    bool? isLoading,
    List<DigitalAlertModel>? alerts,
    String? message,
    bool? isSend,
    Map<int,String>? sendMessages,
  }) {
    return AlarmState(
      isLoading: isLoading ?? this.isLoading,
      alerts: alerts ?? this.alerts,
      message: message ?? this.message,
      isSend: isSend ?? this.isSend,
      sendMessages: sendMessages ?? this.sendMessages,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    alerts,
    message,
    isSend,
    sendMessages,
  ];
}

// part of 'alarm_cubit.dart';
//
//
// abstract class AlarmState {}
//
// class AlarmInitial extends AlarmState {}
//
// class AlarmLoading extends AlarmState {}
//
// class AlarmLoaded extends AlarmState {
//   final List<DigitalAlertModel> alerts;
//   AlarmLoaded(this.alerts);
// }
//
// class AlarmError extends AlarmState {
//   final String message;
//
//   AlarmError(this.message);
// }
