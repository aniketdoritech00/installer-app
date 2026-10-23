import 'package:di_cqur/domain/entities/alarm_entity.dart';
import 'package:di_cqur/domain/repositories/alarm_repository.dart';
import 'package:di_cqur/data/data_sources/local/alarm_local_datasource.dart';
import 'package:di_cqur/data/models/alarm_model.dart';

class AlarmRepositoryImpl implements IAlarmRepository {
  final AlarmLocalDataSource localDataSource;

  AlarmRepositoryImpl(this.localDataSource);

  AlarmEntity _toEntity(DigitalAlertModel model) {
    return AlarmEntity(
      id: model.id,
      phoneNumber: model.phoneNumber,
      alertType: model.alertType,
      dateTime: model.dateTime,
      operator: model.operator,
      eventType: model.eventType,
      message: model.message,
      isAcknowledged: model.isAcknowledged,
      isRequestReset: model.isRequestReset,
    );
  }

  DigitalAlertModel _toModel(AlarmEntity entity) {
    return DigitalAlertModel(
      id: entity.id,
      phoneNumber: entity.phoneNumber,
      alertType: entity.alertType,
      dateTime: entity.dateTime,
      operator: entity.operator,
      eventType: entity.eventType,
      message: entity.message,
      isAcknowledged: entity.isAcknowledged,
      isRequestReset: entity.isRequestReset,
    );
  }

  @override
  Future<List<AlarmEntity>> getAllAlerts() async {
    final models = await localDataSource.getAllAlerts();
    return models.map(_toEntity).toList();
  }

  @override
  Future<List<AlarmEntity>> getAlertsByPhone(String phone) async {
    final models = await localDataSource.getAlertsByPhone(phone);
    return models.map(_toEntity).toList();
  }

  @override
  Future<int> insertAlert(AlarmEntity alert) async {
    return await localDataSource.insertAlert(_toModel(alert));
  }

  @override
  Future<int> acknowledgeAlert(int id) async {
    return await localDataSource.acknowledgeAlert(id);
  }

  @override
  Future<int> acknowledgeAllAlerts() async {
    return await localDataSource.acknowledgeAllAlerts();
  }

  @override
  Future<int> getUnacknowledgedCount() async {
    return await localDataSource.getUnacknowledgedCount();
  }
}
