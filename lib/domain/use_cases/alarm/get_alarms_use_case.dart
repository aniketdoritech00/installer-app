import 'package:di_cqur/domain/entities/alarm_entity.dart';
import 'package:di_cqur/domain/repositories/alarm_repository.dart';

class GetAlarmsUseCase {
  final IAlarmRepository repository;

  GetAlarmsUseCase(this.repository);

  Future<List<AlarmEntity>> call({String? phone}) async {
    if (phone != null && phone.isNotEmpty) {
      return await repository.getAlertsByPhone(phone);
    }
    return await repository.getAllAlerts();
  }
}
