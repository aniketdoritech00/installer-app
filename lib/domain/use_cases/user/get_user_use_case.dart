import '../../entities/user_entity.dart';
import '../../repositories/user_repository.dart';

class GetUserUseCase {
  final IUserRepository repository;

  GetUserUseCase(this.repository);

  Future<UserEntity?> call([int id = 1]) async {
    return await repository.getUserById(id);
  }

  Future<List<UserEntity>> getAll() async {
    return await repository.getAllUsers();
  }
}
