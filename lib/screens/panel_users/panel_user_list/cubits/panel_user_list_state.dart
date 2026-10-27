part of 'panel_user_list_cubit.dart';

abstract class PanelUserListState {
  final Map<int, Map<String, dynamic>> updatedGroups;

  const PanelUserListState({this.updatedGroups = const {}});
}

class PanelUserListInitial extends PanelUserListState {
  const PanelUserListInitial({super.updatedGroups});
}

class PanelUserListLoading extends PanelUserListState {
  const PanelUserListLoading({super.updatedGroups});
}

class PanelUserListLoaded extends PanelUserListState {
  final List<PanelUserModel> users;
  final PanelUserModel? adminUser;

  const PanelUserListLoaded({
    required this.users,
    this.adminUser,
    super.updatedGroups,
  });
}

class PanelUserListError extends PanelUserListState {
  final String message;

  const PanelUserListError(this.message, {super.updatedGroups});
}
