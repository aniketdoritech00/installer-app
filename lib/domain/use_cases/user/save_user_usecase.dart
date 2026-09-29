import '../../entities/user_entity.dart';
import '../../repositories/user_repository.dart';

class SaveUserUseCase {
  final IUserRepository repository;

  SaveUserUseCase(this.repository);

  Future<int> call(UserEntity user) async {
    if (user.id != null && user.id! > 0) {
      return await repository.updateUser(user);
    } else {
      return await repository.insertUser(user);
    }
  }
}
