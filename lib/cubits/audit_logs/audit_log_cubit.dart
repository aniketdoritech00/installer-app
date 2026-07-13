import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:di_cqur/db/db_model/audit_log_model.dart';

import '../../repository/create_audit_log.dart';

part 'audit_log_state.dart';

class AuditLogCubit extends Cubit<AuditLogState> {
  final AuditLogRepository repo = AuditLogRepository();

  AuditLogCubit() : super(AuditLogInitial());

  Future<void> loadLogs() async {
    emit(AuditLogLoading());
    try {
      final logs = await repo.getAllLogs();
      emit(AuditLogLoaded(generateDummyAuditLogs()));
    } catch (e) {
      emit(AuditLogError(e.toString()));
    }
  }

  Future<void> addLog(AuditLogModel log) async {
    await repo.insertLog(log);
    loadLogs();
  }

  Future<void> clearAll() async {
    await repo.clearLogs();
    emit(AuditLogLoaded([]));
  }
}
List<AuditLogModel> generateDummyAuditLogs() {
  return [
    AuditLogModel(
      id: 1,
      timestamp: DateTime.now().subtract(const Duration(minutes: 15)).toIso8601String(),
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
    AuditLogModel(
      id: 2,
      timestamp: DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
      siteId: 105,
      siteName: 'Warehouse East',
      userId: 3,
      userName: 'Sarah Installer',
      smsCommandText: 'SET_PARAM:ZONE_2:SENSITIVITY_HIGH',
      smsResponseText: 'PARAM_SET_FAILED:INVALID_ZONE',
      commandStatus: 'Failed',
      action: 'Command',
      remark: 'Zone 2 does not exist in this device configuration',
    ),
    AuditLogModel(
      id: 3,
      timestamp: DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
      siteId: 108,
      siteName: 'Factory Zone 3',
      userId: 2,
      userName: 'Mike Technician',
      smsCommandText: 'RESTART_DEVICE:FORCE',
      smsResponseText: 'DEVICE_RESTARTING:WAIT_60_SECONDS',
      commandStatus: 'Success',
      action: 'SMS',
      remark: 'Device reboot initiated after firmware update',
    ),
    AuditLogModel(
      id: 4,
      timestamp: DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      siteId: 112,
      siteName: 'Retail Store Main',
      userId: 1,
      userName: 'John Admin',
      smsCommandText: 'UPDATE_CONFIG:ALARM_DELAY=30:SOUND_LEVEL=HIGH',
      smsResponseText: 'CONFIG_UPDATED:ALARM_DELAY_30:SOUND_LEVEL_HIGH',
      commandStatus: 'Success',
      action: 'Update',
      remark: 'Security configuration updated for night mode',
    ),
    AuditLogModel(
      id: 5,
      timestamp: DateTime.now().subtract(const Duration(days: 1, hours: 3)).toIso8601String(),
      siteId: 103,
      siteName: 'Backup Generator Site',
      userId: 4,
      userName: 'Alex Receiver',
      smsCommandText: 'TEST_ALARM:SIREN_ON',
      smsResponseText: 'NO_RESPONSE:TIMEOUT_30S',
      commandStatus: 'Failed',
      action: 'SMS',
      remark: 'Device offline - check power and network connection',
    ),
    AuditLogModel(
      id: 6,
      timestamp: DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
      siteId: 110,
      siteName: 'Bank Branch Security',
      userId: 1,
      userName: 'John Admin',
      smsCommandText: 'DELETE_USER:USER_ID=15',
      smsResponseText: 'USER_DELETED:ID_15:SUCCESS',
      commandStatus: 'Success',
      action: 'Delete',
      remark: 'Temporary installer access removed after project completion',
    ),
    AuditLogModel(
      id: 7,
      timestamp: DateTime.now().subtract(const Duration(days: 2, hours: 8)).toIso8601String(),
      siteId: 107,
      siteName: 'Hospital ICU Monitoring',
      userId: 3,
      userName: 'Sarah Installer',
      smsCommandText: 'CALIBRATE_SENSOR:TEMPERATURE:REF_25C',
      smsResponseText: 'CALIBRATION_SUCCESS:OFFSET_+0.5C',
      commandStatus: 'Success',
      action: 'Command',
      remark: 'Temperature sensor calibration completed - within tolerance',
    ),
    AuditLogModel(
      id: 8,
      timestamp: DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
      siteId: 115,
      siteName: 'Data Server Room',
      userId: 2,
      userName: 'Mike Technician',
      smsCommandText: 'GET_LOGS:LAST_24H',
      smsResponseText: 'LOGS_RETRIEVED:COUNT_245:TRANSMITTING',
      commandStatus: 'Pending',
      action: 'SMS',
      remark: 'Log retrieval in progress - large file transfer',
    ),
    AuditLogModel(
      id: 9,
      timestamp: DateTime.now().subtract(const Duration(days: 4)).toIso8601String(),
      siteId: 102,
      siteName: 'Parking Lot Security',
      userId: 5,
      userName: 'Emma Manager',
      smsCommandText: 'SET_SCHEDULE:LIGHTS_ON=18:00:LIGHTS_OFF=06:00',
      smsResponseText: 'SCHEDULE_SET:ON_18:00:OFF_06:00:CONFIRMED',
      commandStatus: 'Success',
      action: 'Update',
      remark: 'Automatic lighting schedule configured for winter season',
    ),
    AuditLogModel(
      id: 10,
      timestamp: DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
      siteId: 109,
      siteName: 'Water Treatment Plant',
      userId: 1,
      userName: 'John Admin',
      smsCommandText: 'FACTORY_RESET:CONFIRM_CODE=7788',
      smsResponseText: 'FACTORY_RESET_INITIATED:ALL_DATA_CLEARED',
      commandStatus: 'Success',
      action: 'Command',
      remark: 'Device prepared for reallocation to new project site',
    ),
    // Additional logs for more variety
    AuditLogModel(
      id: 11,
      timestamp: DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
      siteId: 116,
      siteName: 'Corporate Office',
      userId: 2,
      userName: 'Mike Technician',
      smsCommandText: 'CHECK_BATTERY:LEVEL',
      smsResponseText: 'BATTERY_LEVEL:45%:CHARGING',
      commandStatus: 'Success',
      action: 'SMS',
      remark: 'Battery health check - charging in progress',
    ),
    AuditLogModel(
      id: 12,
      timestamp: DateTime.now().subtract(const Duration(days: 6)).toIso8601String(),
      siteId: 104,
      siteName: 'Research Lab',
      userId: 3,
      userName: 'Sarah Installer',
      smsCommandText: 'ADD_USER:NAME=Visitor:ACCESS=BASIC',
      smsResponseText: 'USER_ADD_FAILED:DUPLICATE_NAME',
      commandStatus: 'Failed',
      action: 'Update',
      remark: 'Username already exists in the system',
    ),
    AuditLogModel(
      id: 13,
      timestamp: DateTime.now().subtract(const Duration(days: 7)).toIso8601String(),
      siteId: 111,
      siteName: 'Shopping Mall Security',
      userId: 4,
      userName: 'Alex Receiver',
      smsCommandText: 'SET_ALARM_MODE:ARMED_HOME',
      smsResponseText: 'ALARM_MODE_SET:ARMED_HOME:ZONES_ACTIVE_8',
      commandStatus: 'Success',
      action: 'Command',
      remark: 'Security system armed for overnight monitoring',
    ),
  ];
}
