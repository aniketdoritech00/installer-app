import 'package:di_cqur/domain/repositories/alarm_repository.dart';

class AcknowledgeAlarmUseCase {
  final IAlarmRepository repository;

  AcknowledgeAlarmUseCase(this.repository);

  Future<int> call(int alertId) async {
    return await repository.acknowledgeAlert(alertId);
  }
}
