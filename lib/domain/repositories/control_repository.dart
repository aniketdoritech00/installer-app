import '../entities/device_status_entity.dart';
import '../entities/command_log_entity.dart';

abstract class IControlRepository {
  Future<DeviceStatusEntity?> getDeviceStatus(String phoneNo);
  Future<bool> sendArmCommand({
    required String phoneNo,
    required String panelPin,
    required String panelUserId,
  });
  Future<bool> sendDisarmCommand({
    required String phoneNo,
    required String panelPin,
    required String panelUserId,
  });
  Future<bool> sendHooterCommand({
    required String phoneNo,
    required String panelPin,
    required bool turnOn,
  });
  Future<int> logCommand(CommandLogEntity command);
  Future<List<CommandLogEntity>> getCommandLogs(String phoneNo);
}
