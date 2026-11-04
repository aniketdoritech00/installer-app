import '../../repositories/control_repository.dart';

class SendDisarmCommandUseCase {
  final IControlRepository repository;

  SendDisarmCommandUseCase(this.repository);

  Future<bool> call({
    required String phoneNo,
    required String panelPin,
    required String panelUserId,
  }) async {
    return await repository.sendDisarmCommand(
      phoneNo: phoneNo,
      panelPin: panelPin,
      panelUserId: panelUserId,
    );
  }
}
