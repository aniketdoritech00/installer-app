import '../entities/alarm_entity.dart';

abstract class IAlarmRepository {
  Future<List<AlarmEntity>> getAllAlerts();
  Future<List<AlarmEntity>> getAlertsByPhone(String phone);
  Future<int> insertAlert(AlarmEntity alert);
  Future<int> acknowledgeAlert(int id);
  Future<int> acknowledgeAllAlerts();
  Future<int> getUnacknowledgedCount();
}
