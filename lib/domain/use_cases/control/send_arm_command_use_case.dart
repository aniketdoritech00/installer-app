import '../../repositories/control_repository.dart';

class SendArmCommandUseCase {
  final IControlRepository repository;

  SendArmCommandUseCase(this.repository);

  Future<bool> call({
    required String phoneNo,
    required String panelPin,
    required String panelUserId,
  }) async {
    return await repository.sendArmCommand(
      phoneNo: phoneNo,
      panelPin: panelPin,
      panelUserId: panelUserId,
    );
  }
}
