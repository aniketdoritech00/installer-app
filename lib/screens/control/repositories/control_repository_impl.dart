import 'package:di_cqur/domain/entities/command_log_entity.dart';
import 'package:di_cqur/domain/entities/device_status_entity.dart';
import 'package:di_cqur/domain/repositories/control_repository.dart';
import 'package:di_cqur/data/data_sources/local/control_local_datasource.dart';
import 'package:di_cqur/data/data_sources/remote/sms_telephony_datasource.dart';
import 'package:di_cqur/data/models/command_log_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';

class ControlRepositoryImpl implements IControlRepository {
  final ControlLocalDataSource localDataSource;
  final SmsTelephonyDataSource telephonyDataSource;

  ControlRepositoryImpl({
    required this.localDataSource,
    required this.telephonyDataSource,
  });

  DeviceStatusEntity _toStatusEntity(DeviceStatus model) {
    return DeviceStatusEntity(
      userId: model.userId,
      phoneNo: model.phoneNo,
      mainsPower: model.mainsPower,
      solarPower: model.solarPower,
      battery: model.battery,
      signal: model.signal,
      systemStatus: model.systemStatus,
      wiredStatus: model.wiredStatus,
      rfStatus: model.rfStatus,
      wiredAlarm: model.wiredAlarm,
      rfAlarm: model.rfAlarm,
      extAlarm: model.extAlarm,
      receivedAt: model.receivedAt,
    );
  }

  CommandLogEntity _toCommandEntity(CommandLog model) {
    return CommandLogEntity(
      id: model.id,
      userId: model.userId,
      phoneNo: model.phoneNo,
      command: model.command,
      sentAt: model.sentAt,
      status: model.status,
    );
  }

  CommandLog _toCommandModel(CommandLogEntity entity) {
    return CommandLog(
      id: entity.id,
      userId: entity.userId,
      phoneNo: entity.phoneNo,
      command: entity.command,
      sentAt: entity.sentAt,
      status: entity.status,
    );
  }

  @override
  Future<DeviceStatusEntity?> getDeviceStatus(String phoneNo) async {
    final model = await localDataSource.getLatestStatus(phoneNo);
    return model != null ? _toStatusEntity(model) : null;
  }

  @override
  Future<bool> sendArmCommand({
    required String phoneNo,
    required String panelPin,
    required String panelUserId,
  }) async {
    final message = '*$panelPin*$panelUserId*ARM#';
    final result = await telephonyDataSource.sendSms(
      phoneNumber: phoneNo,
      message: message,
    );
    if (result) {
      await localDataSource.insertCommandLog(
        CommandLog(
          phoneNo: phoneNo,
          command: message,
          sentAt: DateTime.now().toIso8601String(),
          status: 'SENT',
        ),
      );
    }
    return result;
  }

  @override
  Future<bool> sendDisarmCommand({
    required String phoneNo,
    required String panelPin,
    required String panelUserId,
  }) async {
    final message = '*$panelPin*$panelUserId*DISARM#';
    final result = await telephonyDataSource.sendSms(
      phoneNumber: phoneNo,
      message: message,
    );
    if (result) {
      await localDataSource.insertCommandLog(
        CommandLog(
          phoneNo: phoneNo,
          command: message,
          sentAt: DateTime.now().toIso8601String(),
          status: 'SENT',
        ),
      );
    }
    return result;
  }

  @override
  Future<bool> sendHooterCommand({
    required String phoneNo,
    required String panelPin,
    required bool turnOn,
  }) async {
    final commandType = turnOn ? 'HON' : 'HOF';
    final message = '*$panelPin*00*$commandType#';
    final result = await telephonyDataSource.sendSms(
      phoneNumber: phoneNo,
      message: message,
    );
    if (result) {
      await localDataSource.insertCommandLog(
        CommandLog(
          phoneNo: phoneNo,
          command: message,
          sentAt: DateTime.now().toIso8601String(),
          status: 'SENT',
        ),
      );
    }
    return result;
  }

  @override
  Future<int> logCommand(CommandLogEntity command) async {
    return await localDataSource.insertCommandLog(_toCommandModel(command));
  }

  @override
  Future<List<CommandLogEntity>> getCommandLogs(String phoneNo) async {
    final models = await localDataSource.getCommandLogs(phoneNo);
    return models.map(_toCommandEntity).toList();
  }
}
