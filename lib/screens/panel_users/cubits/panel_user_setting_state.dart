part of 'panel_user_setting_cubit.dart';

abstract class PanelUserState {
  final String? lastUpdatedPhone;
  PanelUserState({this.lastUpdatedPhone});
}

class PanelUserInitial extends PanelUserState {}

class PanelUserLoading extends PanelUserState {
  PanelUserLoading({super.lastUpdatedPhone});
}

class PanelUserLoaded extends PanelUserState {
  final List<PanelUserModel> users;

  PanelUserLoaded(this.users, {super.lastUpdatedPhone});
}

class PanelUserError extends PanelUserState {
  final String message;

  PanelUserError(this.message, {super.lastUpdatedPhone});
}
