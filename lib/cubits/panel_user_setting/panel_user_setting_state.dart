part of 'panel_user_setting_cubit.dart';



abstract class PanelUserState {}

class PanelUserInitial extends PanelUserState {}

class PanelUserLoading extends PanelUserState {}

class PanelUserLoaded extends PanelUserState {
  final List<PanelUserModel> users;

  PanelUserLoaded(this.users);
}

class PanelUserError extends PanelUserState {
  final String message;

  PanelUserError(this.message);
}

