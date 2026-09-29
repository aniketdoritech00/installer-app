
import 'package:di_cqur/core/services/sim_sms_service.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/panel_user_data_reader.dart';
import 'package:di_cqur/screens/auth/repositories/user_repo.dart';
import 'package:di_cqur/screens/command_logs/cubits/command_log_cubit.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/panel_users/repositories/panel_code_window_repo.dart';
import 'package:di_cqur/screens/panel_users/repositories/panel_user_repository.dart';
import 'package:di_cqur/screens/panel_users/screens/show_panel_user_list.dart';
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

  PanelUserCubit(
    this.commandLogCubit, {
    PanelUserRepository? repository,
    UserRepository? userRepository,
    SiteRepository? siteRepository,
    SimDetailRepository? simDetailRepository,
    PanelCodeWindowRepository? windowRepository,
  })  : repository = repository ?? PanelUserRepository(),
        userRepository = userRepository ?? UserRepository(),
        siteRepository = siteRepository ?? SiteRepository(),
        simDetailRepository = simDetailRepository ?? SimDetailRepository(),
        windowRepository = windowRepository ?? PanelCodeWindowRepository(),
        super(PanelUserInitial());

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
      emit(PanelUserError('Site not found'));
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
      emit(PanelUserLoading(lastUpdatedPhone: simNumber));

      var users = await repository.getAllUsersBySimNumber(simNumber);

      if (users.isEmpty) {
        await _insertBlankUsers(simNumber);
        users = await repository.getAllUsersBySimNumber(simNumber);
      }

      emit(PanelUserLoaded(users, lastUpdatedPhone: simNumber));
    } catch (e, stackTrace) {
      debugPrint("Error in loadUsers: $e\n$stackTrace");
      emit(PanelUserError(e.toString(), lastUpdatedPhone: simNumber));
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

  Future<void> sendTestUSPForAllCodes({
    required String simNumber,
    Duration delay = const Duration(milliseconds: 200),
  }) async {
    try {
      emit(PanelUserLoading());

      for (final int code in DropdownsList.panelUserCodes) {
        final String paddedCode = code.toString().padLeft(2, '0');
        final String command = " TEST USP $paddedCode";

        await _sendSMS(simNumber, command);
        await Future.delayed(delay);
      }

      final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
      emit(PanelUserLoaded(updatedUsers, lastUpdatedPhone: simNumber));
    } catch (e, stackTrace) {
      debugPrint("Error in sendTestUSPForAllCodes: $e\n$stackTrace");
      emit(PanelUserError(e.toString(), lastUpdatedPhone: simNumber));
    }
  }

  Future<void> sendTestUSPForCode({
    required String simNumber,
    required String code,
    Duration delay = const Duration(milliseconds: 200),
    required BuildContext context,
  }) async {
    try {
      emit(PanelUserLoading(lastUpdatedPhone: simNumber));
      final String paddedCode = code.toString().padLeft(2, '0');
      final String command = " TEST USP $paddedCode";

      await _sendSMS(simNumber, command);
      final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
      context.showSuccess(
        'User fetch request sent successfully. Please wait for the panel response.',
      );
      emit(PanelUserLoaded(updatedUsers, lastUpdatedPhone: simNumber));
    } catch (e, stackTrace) {
      debugPrint("Error in sendTestUSPForAllCodes: $e\n$stackTrace");
      emit(PanelUserError(e.toString(), lastUpdatedPhone: simNumber));
    }
  }

  Future<void> sendFullUSPForAllCodes({
    required String userGroupCode,
    required String simNumber,
    required List<PanelUserModel> users,
    Duration delay = const Duration(milliseconds: 800),
  }) async {
    try {
      emit(PanelUserLoading());
      final String paddedCode = userGroupCode.toString().padLeft(2, '0');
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
      emit(PanelUserLoaded(updatedUsers, lastUpdatedPhone: simNumber));
    } catch (e, stackTrace) {
      debugPrint("Error in sendFullUSPForAllCodes: $e\n$stackTrace");
      emit(PanelUserError(e.toString(), lastUpdatedPhone: simNumber));
    }
  }

  Future<void> addPanelUsersBulk(
    String simNumber,
    List<PanelUserDataReader> users, {
    required int getCode,
  }) async {
    try {
      emit(PanelUserLoading());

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
      emit(PanelUserLoaded(updatedUsers, lastUpdatedPhone: simNumber));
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
      emit(PanelUserError(e.toString(), lastUpdatedPhone: simNumber));
    }
  }

  Future<void> deleteUser(String simNumber, int id) async {
    try {
      emit(PanelUserLoading());

      await repository.deleteUser(id);

      final users = await repository.getAllUsersBySimNumber(simNumber);

      emit(PanelUserLoaded(users));
    } catch (e, stackTrace) {
      debugPrint("Error in deleteUser: $e\n$stackTrace");
      emit(PanelUserError(e.toString()));
    }
  }

  Future<void> clearAllUsers() async {
    try {
      await repository.clearAll();
    } catch (e, stackTrace) {
      debugPrint("Error in deleteUser: $e\n$stackTrace");

      emit(PanelUserError(e.toString()));
    }
  }
}
