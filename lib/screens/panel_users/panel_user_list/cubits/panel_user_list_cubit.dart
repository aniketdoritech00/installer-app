import 'package:di_cqur/core/constants/dropdowns_list.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';
import 'package:di_cqur/screens/panel_users/penal_user/cubits/panel_user_setting_cubit.dart';
import 'package:di_cqur/screens/panel_users/repositories/panel_user_repository.dart';
import 'package:di_cqur/screens/panel_users/services/panel_user_update_service.dart';

part 'panel_user_list_state.dart';

class PanelUserListCubit extends Cubit<PanelUserListState> {
  final PanelUserRepository repository;
  final PanelCommandService panelCommandService;

  final Map<int, Map<String, dynamic>> _updatedPanelGroups = {};
  StreamSubscription<PanelUserUpdateEvent>? _liveUpdateSubscription;
  StreamSubscription<List<PanelUserModel>>? _userStreamSubscription;
  String? _activeSimNumber;

  PanelUserListCubit({
    PanelUserRepository? repository,
    PanelCommandService? panelCommandService,
  }) : repository = repository ?? PanelUserRepository(),
       panelCommandService = panelCommandService ?? sl<PanelCommandService>(),
       super(const PanelUserListInitial()) {
    _initLiveUpdateListener();
  }

  void _initLiveUpdateListener() {
    _liveUpdateSubscription = PanelUserUpdateService().onUserUpdated.listen(
      _onLiveUserUpdated,
    );
  }

  void _onLiveUserUpdated(PanelUserUpdateEvent event) async {
    if (_activeSimNumber == null ||
        AppPreferences.normalizePhone(event.simNumber) !=
            AppPreferences.normalizePhone(_activeSimNumber!)) {
      return;
    }

    _updatedPanelGroups[event.groupIndex] = {
      'time': event.updatedTime,
      'lastUserIndex': event.userIndex,
    };
    await _saveUpdatedGroupsToPrefs(event.simNumber);
    await loadUsers(event.simNumber);
  }

  Future<void> _saveUpdatedGroupsToPrefs(String phone) async {
    try {
      final Map<String, dynamic> toSave = {};
      _updatedPanelGroups.forEach((key, value) {
        toSave[key.toString()] = value;
      });
      await AppPreferences.setUpdatedUserGroups(phone, jsonEncode(toSave));
    } catch (e) {
      debugPrint("Error saving updated panel groups: $e");
    }
  }

  Future<void> loadUpdatedGroups(String simNumber) async {
    try {
      await AppPreferences.reload();
      final jsonStr = await AppPreferences.getUpdatedUserGroups(simNumber);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(jsonStr);
        _updatedPanelGroups.clear();
        decoded.forEach((key, value) {
          final int? parsedKey = int.tryParse(key);
          if (parsedKey != null && value is Map) {
            _updatedPanelGroups[parsedKey] = Map<String, dynamic>.from(value);
          }
        });
      }
      _emitStateWithUsers(simNumber);
    } catch (e) {
      debugPrint("Error loading updated groups: $e");
    }
  }

  Future<void> loadUsers(String simNumber) async {
    try {
      _activeSimNumber = simNumber;
      if (state is! PanelUserListLoaded) {
        emit(
          PanelUserListLoading(updatedGroups: Map.from(_updatedPanelGroups)),
        );
      }
      final users = await repository.getAllUsersBySimNumber(simNumber);
      PanelUserModel? admin;
      for (final u in users) {
        if (u.panelCode == 9) {
          admin = u;
          break;
        }
      }
      emit(
        PanelUserListLoaded(
          users: users,
          adminUser: admin,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    } catch (e) {
      emit(
        PanelUserListError(
          e.toString(),
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    }
  }

  void watchUsers(String simNumber) {
    _activeSimNumber = simNumber;
    _userStreamSubscription?.cancel();
    _userStreamSubscription = repository
        .watchUsersBySimNumber(simNumber)
        .listen((users) {
          PanelUserModel? admin;
          for (final u in users) {
            if (u.panelCode == 9) {
              admin = u;
              break;
            }
          }
          emit(
            PanelUserListLoaded(
              users: users,
              adminUser: admin,
              updatedGroups: Map.from(_updatedPanelGroups),
            ),
          );
        });
  }

  Future<void> markGroupOpened({
    required String simNumber,
    required int groupIndex,
  }) async {
    if (_updatedPanelGroups.containsKey(groupIndex)) {
      _updatedPanelGroups.remove(groupIndex);
      await _saveUpdatedGroupsToPrefs(simNumber);
      _emitStateWithUsers(simNumber);
    }
  }

  Future<void> beginUserFetch(String simNumber) async {
    _activeSimNumber = simNumber;
    _emitStateWithUsers(simNumber);
  }

  void _emitStateWithUsers(String simNumber) {
    final current = state;
    if (current is PanelUserListLoaded) {
      emit(
        PanelUserListLoaded(
          users: current.users,
          adminUser: current.adminUser,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    } else {
      loadUsers(simNumber);
    }
  }

  bool isAdminActive(PanelUserModel? user) {
    if (user == null || user.panelCode != 9) return false;
    final role = (user.userType ?? '').toUpperCase();
    return role == 'ADMIN' || user.userTypeIndex == 1;
  }

  Future<void> sendTestUSPForAllCodes({
    required String simNumber,
    int maxAttempts = 3,
    int? panelId,
    String? panelType,
    Duration delay = const Duration(milliseconds: 200),
  }) async {
    try {
      for (final int code in DropdownsList.panelUserCodes) {
        await panelCommandService.testUsp(
          simNumber,
          code.toString(),
          maxAttempts: maxAttempts,
          panelId: panelId,
        );
        await Future.delayed(delay);
      }
    } catch (e) {
      debugPrint("Error in sendTestUSPForAllCodes: $e");
    }
  }

  Future<void> sendTestUSPForCode({
    required String simNumber,
    required String code,
    int maxAttempts = 3,
    int? panelId,
  }) async {
    try {
      await panelCommandService.testUsp(
        simNumber,
        code,
        maxAttempts: maxAttempts,
        panelId: panelId,
      );
    } catch (e) {
      debugPrint("Error in sendTestUSPForCode: $e");
    }
  }

  bool isCommandActive(CommandState commandState) {
    final activeCommand = commandState.activeCommand;
    return commandState.isLoading ||
        (activeCommand != null &&
            (activeCommand.status == CommandStatus.waiting ||
                activeCommand.status == CommandStatus.queued));
  }

  String getDisplayId(int panelId, String? panelType) {
    final type = (panelType ?? '').toLowerCase();
    final isGsm =
        type.contains('gsm') ||
        (type.contains('guard') &&
            !type.contains('ip') &&
            !type.contains('fire'));
    return isGsm ? panelId.toString() : panelId.toString().padLeft(2, '0');
  }

  Future<void> setAdminUser({
    required String simNumber,
    required String name,
    required String phone,
    int? panelId,
  }) async {
    await sl<PanelUserCubit>().setAdminUser(
      simNumber: simNumber,
      name: name,
      phone: phone,
      panelId: panelId,
    );
  }

  Future<void> disableAdminUser({
    required String simNumber,
    String? name,
    String? phone,
    int? panelId,
  }) async {
    await sl<PanelUserCubit>().disableAdminUser(
      simNumber: simNumber,
      name: name,
      phone: phone,
      panelId: panelId,
    );
  }

  @override
  Future<void> close() {
    _liveUpdateSubscription?.cancel();
    _userStreamSubscription?.cancel();
    return super.close();
  }
}
