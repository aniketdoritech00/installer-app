import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:di_cqur/domain/entities/audit_log_entity.dart';
import 'package:di_cqur/domain/use_cases/settings/get_audit_logs_use_case.dart';
import 'package:di_cqur/core/di/injection_container.dart';
import 'audit_log_state.dart';

export 'audit_log_state.dart';

class AuditLogCubit extends Cubit<AuditLogState> {
  final GetAuditLogsUseCase _useCase;

  AuditLogCubit({GetAuditLogsUseCase? useCase})
    : _useCase = useCase ?? sl<GetAuditLogsUseCase>(),
      super(AuditLogInitial());

  Future<void> loadLogs() async {
    emit(AuditLogLoading(lastUpdatedPhone: state.lastUpdatedPhone));
    try {
      final logs = await _useCase.execute();
      emit(
        AuditLogLoaded(
          logs.isNotEmpty ? logs : _generateDummyAuditLogs(),
          lastUpdatedPhone: state.lastUpdatedPhone,
        ),
      );
    } catch (e) {
      emit(
        AuditLogError(e.toString(), lastUpdatedPhone: state.lastUpdatedPhone),
      );
    }
  }

  Future<void> addLog(AuditLogEntity log) async {
    await _useCase.addLog(log);
    await loadLogs();
  }

  Future<void> clearAll() async {
    await _useCase.clearAll();
    emit(AuditLogLoaded([], lastUpdatedPhone: state.lastUpdatedPhone));
  }
}

List<AuditLogEntity> _generateDummyAuditLogs() {
  return [
    AuditLogEntity(
      id: 1,
      timestamp: DateTime.now()
          .subtract(const Duration(minutes: 15))
          .toIso8601String(),
      siteId: 101,
      siteName: 'Main Data Center',
      userId: 1,
      userName: 'John Admin',
      smsCommandText: 'GET_STATUS:DEVICE_101:ALL',
      smsResponseText: 'STATUS_OK:POWER_ON:BATTERY_85:SIGNAL_GOOD',
      commandStatus: 'Success',
      action: 'SMS',
      remark: 'Routine device status check completed',
    ),
    AuditLogEntity(
      id: 2,
      timestamp: DateTime.now()
          .subtract(const Duration(hours: 2))
          .toIso8601String(),
      siteId: 105,
      siteName: 'Warehouse East',
      userId: 3,
      userName: 'Alice Supervisor',
      smsCommandText: 'ARM_PERIMETER:DEVICE_105',
      smsResponseText: 'ARMED_SUCCESS:ZONES_8_ACTIVE',
      commandStatus: 'Success',
      action: 'SMS',
      remark: 'End of shift perimeter arming',
    ),
  ];
}
