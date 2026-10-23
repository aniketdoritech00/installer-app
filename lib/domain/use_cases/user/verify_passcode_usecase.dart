import '../../repositories/user_repository.dart';

class VerifyPasscodeUseCase {
  final IUserRepository repository;

  VerifyPasscodeUseCase(this.repository);

  Future<bool> call(String enteredPin) async {
    return await repository.verifyPasscode(enteredPin);
  }
}
