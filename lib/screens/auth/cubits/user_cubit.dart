
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/user_model.dart';
import 'package:di_cqur/screens/auth/repositories/user_repo.dart';

part 'user_state.dart';


class UserCubit extends Cubit<UserState> {
  final UserRepository repository;

  UserCubit(this.repository) : super(UserInitial());

  Future<void> loadUsers() async {
    emit(UserLoading());
    try {
      final users = await repository.getAll();
      emit(UserLoaded(users));
    } catch (e) {
      emit(UserError(e.toString()));
    }
  }

  Future<void> getFirstUser() async {
    emit(UserLoading());
    try {
      final users = await repository.getFirstUser();
      emit(FirstUserLoaded(users));
    } catch (e) {
      emit(UserError(e.toString()));
    }
  }
  Future<void> getByPhone(String phone) async {
    emit(UserLoading());
    try {
      final users = await repository.getByPhone(phone);
      emit(UserLoadedByPhone(users));
    } catch (e) {
      emit(UserError(e.toString()));
    }
  }

  Future<void> addUser(UserModel user) async {
    emit(UserLoading());
    try {
      await repository.insert(user);
      emit(UserSaved());
      loadUsers();
    } catch (e) {
      emit(UserError(e.toString()));
    }
  }

  Future<void> updateUser(UserModel user) async {
    emit(UserLoading());
    try {
      await repository.update(user);
      emit(UserSaved());
      loadUsers();
    } catch (e) {
      emit(UserError(e.toString()));
    }
  }

  Future<void> deleteUser(int id) async {
    emit(UserLoading());
    try {
      await repository.delete(id);
      loadUsers();
    } catch (e) {
      emit(UserError(e.toString()));
    }
  }
}
