part of 'user_cubit.dart';



abstract class UserState {}

class UserInitial extends UserState {}

class UserLoading extends UserState {}

class UserLoaded extends UserState {
  final List<UserModel> users;
  UserLoaded(this.users);
}
class UserLoadedByPhone extends UserState {
  final UserModel? users;
  UserLoadedByPhone(this.users);
}
class FirstUserLoaded extends UserState {
  final UserModel? users;
  FirstUserLoaded(this.users);
}

class UserSaved extends UserState {}

class UserError extends UserState {
  final String message;
  UserError(this.message);
}
