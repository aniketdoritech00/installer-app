import 'package:di_cqur/core/services/sim_sms_service.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/panel_user_data_reader.dart';
import 'package:di_cqur/screens/auth/repositories/user_repo.dart';
import 'package:di_cqur/screens/command_logs/cubits/command_log_cubit.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/panel_users/repositories/panel_code_window_repo.dart';
import 'package:di_cqur/screens/panel_users/repositories/panel_user_repository.dart';
import 'package:di_cqur/screens/panel_users/services/panel_user_update_service.dart';
import 'package:di_cqur/screens/settings/repositories/sim_details_repo.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:di_cqur/core/constants/dropdowns_list.dart';
import 'package:di_cqur/data/models/command_log_model.dart';
import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';
import 'package:di_cqur/data/models/panel_code_window_map_model.dart';

part 'panel_user_setting_state.dart';

class PanelUserCubit extends Cubit<PanelUserState> {
  final PanelUserRepository repository;
  final UserRepository userRepository;
  final SiteRepository siteRepository;
  final SimDetailRepository simDetailRepository;
  final CommandLogCubit commandLogCubit;
  final PanelCodeWindowRepository windowRepository;
  final String simNumber = '';

  final Map<int, Map<String, dynamic>> _updatedPanelGroups = {};
  StreamSubscription<PanelUserUpdateEvent>? _liveUpdateSubscription;

  Map<int, Map<String, dynamic>> get updatedGroups =>
      Map.unmodifiable(_updatedPanelGroups);

  PanelUserCubit(
    this.commandLogCubit, {
    PanelUserRepository? repository,
    UserRepository? userRepository,
    SiteRepository? siteRepository,
    SimDetailRepository? simDetailRepository,
    PanelCodeWindowRepository? windowRepository,
  }) : repository = repository ?? PanelUserRepository(),
       userRepository = userRepository ?? UserRepository(),
       siteRepository = siteRepository ?? SiteRepository(),
       simDetailRepository = simDetailRepository ?? SimDetailRepository(),
       windowRepository = windowRepository ?? PanelCodeWindowRepository(),
       super(PanelUserInitial()) {
    _initLiveUpdateListener();
  }

  void _initLiveUpdateListener() {
    _liveUpdateSubscription = PanelUserUpdateService().onUserUpdated.listen(
      _onLiveUserUpdated,
    );
  }

  void _onLiveUserUpdated(PanelUserUpdateEvent event) async {
    debugPrint(
      "🔥 Live SMS Event for User Index: ${event.userIndex} -> Mapped to Group: ${event.groupIndex}",
    );
    if (event.userIndex == 9) {
      await loadUsers(event.simNumber);
    }
    _updatedPanelGroups[event.groupIndex] = {
      'time': event.updatedTime,
      'lastUserIndex': event.userIndex,
    };
    await _saveUpdatedGroupsToPrefs(event.simNumber);
    _emitCurrentWithUpdatedGroups(event.simNumber);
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

  void _emitCurrentWithUpdatedGroups(String? phone) {
    final current = state;
    final groupsCopy = Map<int, Map<String, dynamic>>.from(_updatedPanelGroups);
    if (current is PanelUserLoaded) {
      emit(
        PanelUserLoaded(
          current.users,
          lastUpdatedPhone: phone ?? current.lastUpdatedPhone,
          updatedGroups: groupsCopy,
        ),
      );
    } else if (current is PanelUserLoading) {
      emit(
        PanelUserLoading(
          lastUpdatedPhone: phone ?? current.lastUpdatedPhone,
          updatedGroups: groupsCopy,
        ),
      );
    } else if (current is PanelUserError) {
      emit(
        PanelUserError(
          current.message,
          lastUpdatedPhone: phone ?? current.lastUpdatedPhone,
          updatedGroups: groupsCopy,
        ),
      );
    } else {
      emit(PanelUserInitial(updatedGroups: groupsCopy));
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
      } else {
        _updatedPanelGroups.clear();
      }
      _emitCurrentWithUpdatedGroups(simNumber);
    } catch (e) {
      debugPrint("Error loading persisted updated groups: $e");
    }
  }

  Future<void> markGroupOpened({
    required String simNumber,
    required int groupIndex,
  }) async {
    if (_updatedPanelGroups.containsKey(groupIndex)) {
      _updatedPanelGroups.remove(groupIndex);
      await _saveUpdatedGroupsToPrefs(simNumber);
      _emitCurrentWithUpdatedGroups(simNumber);
    }
  }

  Future<void> addCommandLogs(
    String phoneNo,
    String command,
    String status,
    int userId, {
    bool isAction = false,
  }) async {
    commandLogCubit.addLog(
      CommandLog(
        userId: userId,
        phoneNo: phoneNo,
        command: command,
        sentAt: DateTime.now().toIso8601String(),
        status: status,
      ),
      isAction: isAction,
    );
  }

  Future<String?> detectCommand(String command, String phoneNo) async {
    final site = await siteRepository.getByPhone(phoneNo);

    if (site == null) {
      emit(
        PanelUserError(
          'Site not found',
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
      return null;
    }

    final protectionMode = site.smsProtocolType.toLowerCase();
    final int panelPin = int.tryParse(site.panelPin) ?? 0;

    String userIdPin = "00";

    if (site.panelUserID.isNotEmpty) {
      userIdPin = site.panelUserID.toString().padLeft(1, '0');
    }

    final requiresPin = protectionMode == 'id-passcode';
    final passcodeMode = protectionMode == 'passcode';

    String smsMessage;
    if (requiresPin || passcodeMode) {
      smsMessage = passcodeMode
          ? "$userIdPin$panelPin$command"
          : "$panelPin$command";
      return smsMessage;
    } else {
      smsMessage = command;
      return smsMessage;
    }
  }

  Future<void> loadUsers(String simNumber) async {
    try {
      emit(
        PanelUserLoading(
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );

      var users = await repository.getAllUsersBySimNumber(simNumber);

      if (users.isEmpty) {
        await _insertBlankUsers(simNumber);
        users = await repository.getAllUsersBySimNumber(simNumber);
      }

      emit(
        PanelUserLoaded(
          users,
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    } catch (e, stackTrace) {
      debugPrint("Error in loadUsers: $e\n$stackTrace");
      emit(
        PanelUserError(
          e.toString(),
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    }
  }

  Future<void> _insertBlankUsers(String simNumber) async {
    final now = DateTime.now().toIso8601String();

    for (int code = 0; code < 50; code++) {
      final blankUser = PanelUserModel(
        panelSimNumber: simNumber,
        phoneNo: "",
        createdAt: now,
        panelCode: code,
        name: null,
        userId: null,
        userType: null,
        userTypeIndex: null,
        receiverGroup: null,
      );

      await repository.insertUser(blankUser);
    }
  }

  Future<bool> _hasSmsPermission() async {
    var sms = await Permission.sms.status;
    var phone = await Permission.phone.status;

    if (!sms.isGranted) {
      sms = await Permission.sms.request();
    }
    if (!phone.isGranted) {
      phone = await Permission.phone.request();
    }

    return sms.isGranted && phone.isGranted;
  }

  Future<void> _sendSMS(
    String phoneNo,
    String command, {
    bool isAction = false,
  }) async {
    final finalCommand = await detectCommand(command, phoneNo);
    if (!await _hasSmsPermission()) {
      await addCommandLogs(
        phoneNo,
        finalCommand ?? "NA",
        "SKIPPED: no permission",
        1,
        isAction: isAction,
      );
      return;
    }
    await addCommandLogs(
      phoneNo,
      finalCommand ?? "NA",
      "SEND",
      1,
      isAction: isAction,
    );
    await SimSmsService.sendSms(
      phoneNumber: phoneNo,
      message: finalCommand ?? command,
      statusListener: (status) {
        safePrint('sms sent status => $status');
      },
    );
  }

  String buildUSPCommand({
    String? userCode,
    required List<PanelUserModel> users,
  }) {
    final buffer = StringBuffer();
    buffer.write(userCode != null ? "USP $userCode," : "USP ");

    for (final user in users) {
      buffer.write(
        "${user.name ?? ''},"
        "${user.phoneNo},"
        "${user.userTypeIndex ?? 0},"
        "${user.receiverGroup ?? '0'}%",
      );
    }

    return buffer.toString();
  }

  bool _isGsmPanel(String? panelType) {
    final type = (panelType ?? '').toLowerCase().trim();
    if (type.contains('ip')) return false;
    if (type.contains('fire')) return false;
    return type.contains('gsm') || type.contains('guard');
  }

  String _formatUserCode(String code, String? panelType) {
    final clean = code.trim();
    if (clean.isEmpty) return clean;
    if (_isGsmPanel(panelType)) {
      final intVal = int.tryParse(clean);
      return intVal != null
          ? intVal.toString()
          : (clean.length > 1 ? clean.substring(clean.length - 1) : clean);
    } else {
      return clean.padLeft(2, '0');
    }
  }

  Future<void> sendTestUSPForAllCodes({
    required String simNumber,
    int maxAttempts = 3,
    int? panelId,
    Duration delay = const Duration(milliseconds: 200),
  }) async {
    try {
      final site = panelId != null
          ? await siteRepository.getById(panelId) ??
              await siteRepository.getByPhone(simNumber)
          : await siteRepository.getByPhone(simNumber);

      for (final int code in DropdownsList.panelUserCodes) {
        final String formattedCode =
            _formatUserCode(code.toString(), site?.panelType);
        await sl<PanelCommandService>().testUsp(
          simNumber,
          formattedCode,
          maxAttempts: maxAttempts,
          panelId: panelId,
        );
        await Future.delayed(delay);
      }
    } catch (e, stackTrace) {
      debugPrint("Error in sendTestUSPForAllCodes: $e\n$stackTrace");
      emit(
        PanelUserError(
          e.toString(),
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    }
  }

  Future<void> sendTestUSPForCode({
    required String simNumber,
    required String code,
    int maxAttempts = 3,
    int? panelId,
  }) async {
    try {
      final site = panelId != null
          ? await siteRepository.getById(panelId) ??
              await siteRepository.getByPhone(simNumber)
          : await siteRepository.getByPhone(simNumber);

      final String formattedCode = _formatUserCode(code, site?.panelType);
      await sl<PanelCommandService>().testUsp(
        simNumber,
        formattedCode,
        maxAttempts: maxAttempts,
        panelId: panelId,
      );
    } catch (e, stackTrace) {
      debugPrint("Error in sendTestUSPForCode: $e\n$stackTrace");
      emit(
        PanelUserError(
          e.toString(),
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    }
  }

  Future<void> sendFullUSPForAllCodes({
    required String userGroupCode,
    required String simNumber,
    required List<PanelUserModel> users,
    Duration delay = const Duration(milliseconds: 800),
  }) async {
    try {
      emit(
        PanelUserLoading(
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
      final site = await siteRepository.getByPhone(simNumber);
      final String paddedCode = _formatUserCode(userGroupCode, site?.panelType);
      final String command = buildUSPCommand(
        userCode: paddedCode,
        users: users,
      );

      await _sendSMS(simNumber, command, isAction: true);
      await Future.delayed(delay);

      for (final user in users) {
        await repository.insertUser(user);
      }

      final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
      emit(
        PanelUserLoaded(
          updatedUsers,
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    } catch (e, stackTrace) {
      debugPrint("Error in sendFullUSPForAllCodes: $e\n$stackTrace");
      emit(
        PanelUserError(
          e.toString(),
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    }
  }

  Future<void> setAdminUser({
    required String simNumber,
    required String name,
    required String phone,
    int? panelId,
  }) async {
    try {
      final cleanSim = AppUtils.cleanPhoneNumber(simNumber);
      await AppPreferences.setPendingAdminUser(
        cleanSim,
        jsonEncode({
          'name': name.trim(),
          'phone': phone.trim(),
          'enable': true,
        }),
      );

      await sl<PanelCommandService>().setAdminUser(
        simNumber,
        name: name.trim(),
        mobileNumber: phone.trim(),
        enable: true,
        panelId: panelId,
      );
    } catch (e, stackTrace) {
      debugPrint("Error in setAdminUser: $e\n$stackTrace");
      emit(
        PanelUserError(
          e.toString(),
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    }
  }

  Future<void> disableAdminUser({
    required String simNumber,
    String? name,
    String? phone,
    int? panelId,
  }) async {
    try {
      final existing = await repository.getAllUsersBySimNumber(simNumber);
      PanelUserModel? current;
      for (final u in existing) {
        if (u.panelCode == 9) {
          current = u;
          break;
        }
      }

      final finalName = name ?? current?.name ?? '';
      final finalPhone = phone ?? current?.phoneNo ?? '';

      final cleanSim = AppUtils.cleanPhoneNumber(simNumber);
      await AppPreferences.setPendingAdminUser(
        cleanSim,
        jsonEncode({
          'name': finalName.trim(),
          'phone': finalPhone.trim(),
          'enable': false,
        }),
      );

      await sl<PanelCommandService>().setAdminUser(
        simNumber,
        name: finalName,
        mobileNumber: finalPhone,
        enable: false,
        panelId: panelId,
      );
    } catch (e, stackTrace) {
      debugPrint("Error in disableAdminUser: $e\n$stackTrace");
      emit(
        PanelUserError(
          e.toString(),
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    }
  }

  Future<void> addPanelUsersBulk(
    String simNumber,
    List<PanelUserDataReader> users, {
    required int getCode,
  }) async {
    try {
      emit(
        PanelUserLoading(
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );

      final List<int?> slotIds = List.filled(5, null);
      for (int i = 0; i < users.length && i < 5; i++) {
        final insertedId = await repository.insertUser(
          users[i].toModel(simNumber),
        );
        slotIds[i] = insertedId;
      }

      await windowRepository.upsertWindow(
        PanelCodeWindowMap(
          panelSimNumber: simNumber,
          getCode: getCode,
          slot0UserId: slotIds[0],
          slot1UserId: slotIds[1],
          slot2UserId: slotIds[2],
          slot3UserId: slotIds[3],
          slot4UserId: slotIds[4],
          updatedAt: DateTime.now().toIso8601String(),
        ),
      );

      final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
      emit(
        PanelUserLoaded(
          updatedUsers,
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
      final String formattedTime = DateFormat(
        'hh:mm:ss a',
      ).format(DateTime.now());
      PanelUserUpdateService().notifyUserUpdated(
        userIndex: getCode,
        updatedTime: formattedTime,
        simNumber: simNumber,
      );
    } catch (e, stackTrace) {
      debugPrint("Error in addPanelUsersBulk: $e\n$stackTrace");
      emit(
        PanelUserError(
          e.toString(),
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    }
  }

  Future<void> deleteUser(String simNumber, int id) async {
    try {
      emit(
        PanelUserLoading(
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );

      await repository.deleteUser(id);

      final users = await repository.getAllUsersBySimNumber(simNumber);

      emit(
        PanelUserLoaded(
          users,
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    } catch (e, stackTrace) {
      debugPrint("Error in deleteUser: $e\n$stackTrace");
      emit(
        PanelUserError(
          e.toString(),
          lastUpdatedPhone: simNumber,
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    }
  }

  Future<void> clearAllUsers() async {
    try {
      await repository.clearAll();
    } catch (e, stackTrace) {
      debugPrint("Error in deleteUser: $e\n$stackTrace");

      emit(
        PanelUserError(
          e.toString(),
          updatedGroups: Map.from(_updatedPanelGroups),
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _liveUpdateSubscription?.cancel();
    return super.close();
  }
}
