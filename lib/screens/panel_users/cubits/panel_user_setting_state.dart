part of 'panel_user_setting_cubit.dart';

abstract class PanelUserState {
  final String? lastUpdatedPhone;
  final Map<int, Map<String, dynamic>>? _updatedGroups;

  PanelUserState({
    this.lastUpdatedPhone,
    Map<int, Map<String, dynamic>>? updatedGroups,
  }) : _updatedGroups = updatedGroups;

  Map<int, Map<String, dynamic>> get updatedGroups =>
      _updatedGroups ?? const {};
}

class PanelUserInitial extends PanelUserState {
  PanelUserInitial({super.updatedGroups});
}

class PanelUserLoading extends PanelUserState {
  PanelUserLoading({super.lastUpdatedPhone, super.updatedGroups});
}

class PanelUserLoaded extends PanelUserState {
  final List<PanelUserModel> users;

  PanelUserLoaded(
    this.users, {
    super.lastUpdatedPhone,
    super.updatedGroups,
  });
}

class PanelUserError extends PanelUserState {
  final String message;

  PanelUserError(
    this.message, {
    super.lastUpdatedPhone,
    super.updatedGroups,
  });
}
