import 'package:another_telephony/telephony.dart';
import 'package:di_cqur/service/sim_sms_service.dart';
import 'package:di_cqur/ui/widgets/custom_top_snack_bar.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/panel_user_data_reader.dart';
import 'package:di_cqur/ui/screens/show_panel_user/show_panel_user_list.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../constants/dropdowns_list.dart';
import '../../db/db_model/command_log_model.dart';
import '../../db/db_model/settings_model/panel_user_model.dart';
import '../../model/panel_code_window_map_model.dart';
import '../../repository/panel_code_window_repo.dart';
import '../../repository/panel_user_repository.dart';
import '../../repository/sim_details_repo.dart';
import '../../repository/site_repo.dart';
import '../../repository/user_repo.dart';

part 'panel_user_setting_state.dart';

class PanelUserCubit extends Cubit<PanelUserState> {
  final PanelUserRepository repository = PanelUserRepository();
  final Telephony _telephony = Telephony.instance;
  final UserRepository userRepository = UserRepository();
  final SiteRepository siteRepository = SiteRepository();
  final SimDetailRepository simDetailRepository = SimDetailRepository();
  final CommandLogCubit commandLogCubit;
  final PanelCodeWindowRepository windowRepository =
      PanelCodeWindowRepository();
  final String simNumber = '';

  PanelUserCubit(this.commandLogCubit) : super(PanelUserInitial());

  // ─────────────────────────────────────────────────────────────────
  // COMMAND LOG HELPER
  // status: "SEND" | "SUCCESS" | "FAILED" | "SKIPPED"
  // ─────────────────────────────────────────────────────────────────
  Future<void> addCommandLogs(
    String phoneNo,
    String command,
    String status,
    int userId,
  ) async {
    commandLogCubit.addLog(
      CommandLog(
        userId: userId,
        phoneNo: phoneNo,
        command: command,
        sentAt: DateTime.now().toIso8601String(),
        status: status,
      ),
    );
  }

  Future<String?> detectCommand(String command, String phoneNo) async {
    debugPrint("========== detectCommand START ==========");
    debugPrint("Input command: $command");
    debugPrint("Input phoneNo: $phoneNo");

    // Get Site
    final site = await siteRepository.getByPhone(phoneNo);

    debugPrint("Fetched site: $site");
    debugPrint("Site simNumber: ${site?.simNumber}");
    debugPrint("Site name: ${site?.siteName}");

    if (site == null) {
      debugPrint("ERROR: Site not found");
      emit(PanelUserError('Site not found'));
      return null;
    }

    // Get SIM
    final sim = await simDetailRepository.getById();

    debugPrint("Fetched sim: $sim");
    debugPrint("SIM number: ${sim?.number}");

    if (sim == null || sim.number == null || sim.number!.isEmpty) {
      debugPrint("ERROR: SIM not found");
      emit(PanelUserError('SIM not found'));
      return null;
    }

    final protectionMode = site.smsProtocolType.toLowerCase();
    final int panelPin = int.tryParse(site.panelPin) ?? 0;

    debugPrint("Protection mode: $protectionMode");
    debugPrint("Raw panel pin: ${site.panelPin}");
    debugPrint("Parsed panel pin: $panelPin");

    // User ID PIN
    String userIdPin = "00";

    debugPrint("Raw panelUserID: ${site.panelUserID}");

    if (site.panelUserID.isNotEmpty) {
      userIdPin = site.panelUserID.toString().padLeft(2, '0');
    }

    debugPrint("Parsed userIdPin: $userIdPin");

    final requiresPin = protectionMode == 'id-passcode';
    final passcodeMode = protectionMode == 'passcode';

    debugPrint("requiresPin: $requiresPin");
    debugPrint("passcodeMode: $passcodeMode");

    String smsMessage;
    if (requiresPin || passcodeMode) {
      debugPrint("Protected command detected");

      smsMessage = passcodeMode
          ? "$userIdPin$panelPin$command"
          : "$panelPin$command";

      debugPrint("Generated protected command: $smsMessage");
      debugPrint("========== detectCommand END ==========");
      return smsMessage;
    } else {
      debugPrint("Plain command (no auth)");
      smsMessage = command;
      debugPrint("Generated plain command: $smsMessage");
      debugPrint("========== detectCommand END ==========");
      return smsMessage;
    }
  }

  Future<void> loadUsers(String simNumber) async {
    debugPrint("loadUsers called with simNumber: $simNumber");

    try {
      emit(PanelUserLoading());
      await addCommandLogs(simNumber, "LOAD_USERS", "SEND", 1);
      // repository.clearAll();

      var users = await repository.getAllUsersBySimNumber(simNumber);

      debugPrint("Users loaded: ${users.length}");

      if (users.isEmpty) {
        debugPrint("No users found — inserting 50 blank placeholder records");
        await _insertBlankUsers(simNumber);
        users = await repository.getAllUsersBySimNumber(simNumber);
        debugPrint("Users after blank insert: ${users.length}");
      }

      // users = users.reversed.toList();

      await addCommandLogs(
        simNumber,
        "LOAD_USERS → ${users.length} records",
        "SUCCESS",
        1,
      );

      emit(PanelUserLoaded(users));
    } catch (e, stackTrace) {
      debugPrint("Error in loadUsers: $e\n$stackTrace");
      await addCommandLogs(simNumber, "LOAD_USERS", "FAILED: $e", 1);
      emit(PanelUserError(e.toString()));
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

  // Future<void> loadUsers(String simNumber) async {
  //   debugPrint("loadUsers called with simNumber: $simNumber");
  //
  //   try {
  //     emit(PanelUserLoading());
  //     await addCommandLogs(simNumber, "LOAD_USERS", "SEND", 1);
  //
  //     var users = await repository.getAllUsersBySimNumber(simNumber);
  //
  //     debugPrint("Users loaded: ${users.length}");
  //     users = users.reversed.toList();
  //
  //     await addCommandLogs(
  //       simNumber,
  //       "LOAD_USERS → ${users.length} records",
  //       "SUCCESS",
  //       1,
  //     );
  //
  //     emit(PanelUserLoaded(users));
  //   } catch (e, stackTrace) {
  //     debugPrint("Error in loadUsers: $e\n$stackTrace");
  //     await addCommandLogs(simNumber, "LOAD_USERS", "FAILED: $e", 1);
  //     emit(PanelUserError(e.toString()));
  //   }
  // }

  // ─────────────────────────────────────────────────────────────────
  // PERMISSIONS
  // ─────────────────────────────────────────────────────────────────
  Future<bool> _hasPermission() async {
    return await _telephony.requestPhoneAndSmsPermissions ?? false;
  }

  Future<bool> _hasSmsPermission() async {
    final sms = await Permission.sms.status;
    final phone = await Permission.phone.status;
    return sms.isGranted && phone.isGranted;
  }

  // ─────────────────────────────────────────────────────────────────
  // SEND SMS (logs SEND before sending, SKIPPED if no permission)
  // ─────────────────────────────────────────────────────────────────
  Future<void> _sendSMS(String phoneNo, String command) async {
    final finalCommand = await detectCommand(command, phoneNo);
    if (!await _hasSmsPermission()) {
      debugPrint("SMS permission denied — skipping: $finalCommand");
      await addCommandLogs(
        phoneNo,
        finalCommand ?? "NA",
        "SKIPPED: no permission",
        1,
      );
      return;
    }
    debugPrint("SMS final Command :->  $finalCommand");
    await addCommandLogs(phoneNo, finalCommand ?? "NA", "SEND", 1);
    await SimSmsService.sendSms(
      phoneNumber: phoneNo,
      message: finalCommand ?? command,
      statusListener: (status) {
        print('sms sent status => $status');
      },
    );
    // await _telephony.sendSms(to: phoneNo, message: finalCommand ?? command);
  }

  // ─────────────────────────────────────────────────────────────────
  // BUILD USP COMMAND
  // ─────────────────────────────────────────────────────────────────
  String buildUSPCommand({
    String? userCode,
    required List<PanelUserModel> users,
  }) {
    final buffer = StringBuffer();
    buffer.write(userCode != null ? "USP $userCode," : "USP ");

    for (final user in users) {
      // if (user.phoneNo.isEmpty) continue;
      buffer.write(
        "${user.name ?? ''},"
        "${user.phoneNo},"
        "${user.userTypeIndex ?? 0},"
        "${user.receiverGroup ?? '0'}%",
      );
    }

    return buffer.toString();
  }

  //
  // // ─────────────────────────────────────────────────────────────────
  // // DETECT AUTH CODE (passcode / id-passcode / none)
  // // ─────────────────────────────────────────────────────────────────
  // Future<String?> _detectCommand(String phoneNo) async {
  //   final user = await userRepository.getFirstUser();
  //   final site = await siteRepository.getByPhone(phoneNo);
  //
  //   if (site == null || site.simNumber == null) return null;
  //
  //   final protectionMode = (site.smsProtocolType ?? '').toLowerCase();
  //   final int panelPin = int.tryParse(site.panelPin ?? '') ?? 0;
  //
  //   String userIdPin = "00";
  //   if (user?.userId != null) {
  //     userIdPin = user!.userId.toString().padLeft(2, '0');
  //   }
  //
  //   if (protectionMode == 'id-passcode') return panelPin.toString();
  //   if (protectionMode == 'passcode') return '$userIdPin$panelPin';
  //
  //   return null;
  // }

  // ─────────────────────────────────────────────────────────────────
  // 1. TEST USP — "TEST USP 00" ... "TEST USP 09"
  // ─────────────────────────────────────────────────────────────────
  Future<void> sendTestUSPForAllCodes({
    required String simNumber,
    Duration delay = const Duration(milliseconds: 200),
  }) async {
    try {
      emit(PanelUserLoading());
      await addCommandLogs(simNumber, "TEST_USP_ALL → START", "SEND", 1);

      for (final int code in DropdownsList.panelUserCodes) {
        final String paddedCode = code.toString().padLeft(2, '0');
        final String command = " TEST USP $paddedCode";

        debugPrint("Sending TEST USP [$paddedCode]: $command");
        await _sendSMS(simNumber, command);
        // _sendSMS already logs SEND; log SUCCESS after send completes
        await addCommandLogs(simNumber, command, "SUCCESS", 1);

        await Future.delayed(delay);
      }

      await addCommandLogs(simNumber, "TEST_USP_ALL → DONE", "SUCCESS", 1);

      final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
      emit(PanelUserLoaded(updatedUsers));
    } catch (e, stackTrace) {
      debugPrint("Error in sendTestUSPForAllCodes: $e\n$stackTrace");
      await addCommandLogs(simNumber, "TEST_USP_ALL", "FAILED: $e", 1);
      emit(PanelUserError(e.toString()));
    }
  }

  Future<void> sendTestUSPForCode({
    required String simNumber,
    required String code,
    Duration delay = const Duration(milliseconds: 200),
    required BuildContext context,
  }) async {
    try {
      emit(PanelUserLoading());
      await addCommandLogs(simNumber, "TEST_USP_ALL → START", "SEND", 1);

      // for (final int code in DropdownsList.panelUserCodes) {
      final String paddedCode = code.toString().padLeft(2, '0');
      final String command = " TEST USP $paddedCode";

      debugPrint("Sending TEST USP [$paddedCode]: $command");
      await _sendSMS(simNumber, command);
      // _sendSMS already logs SEND; log SUCCESS after send completes
      await addCommandLogs(simNumber, command, "SUCCESS", 1);

      // await Future.delayed(delay);
      //  }

      // await addCommandLogs(simNumber, "TEST_USP_ALL → DONE", "SUCCESS", 1);

      final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
      AppSnackBar.show(
        context,
        message:
            "User fetch request sent successfully. Please wait for the panel response.",
        type: SnackType.success,
      );
      emit(PanelUserLoaded(updatedUsers));
    } catch (e, stackTrace) {
      debugPrint("Error in sendTestUSPForAllCodes: $e\n$stackTrace");
      await addCommandLogs(simNumber, "TEST_USP_ALL", "FAILED: $e", 1);
      emit(PanelUserError(e.toString()));
    }
  }

  // ─────────────────────────────────────────────────────────────────
  // 2. FULL USP — "USP 00,Name,Phone,type,group%..." for each code
  // ─────────────────────────────────────────────────────────────────
  Future<void> sendFullUSPForAllCodes({
    required String userGroupCode,
    required String simNumber,
    required List<PanelUserModel> users,
    Duration delay = const Duration(milliseconds: 800),
  }) async {
    try {
      emit(PanelUserLoading());
      await addCommandLogs(simNumber, "${users.length} users)", "SEND", 1);
      final String paddedCode = userGroupCode.toString().padLeft(2, '0');
      final String command = buildUSPCommand(
        userCode: paddedCode,
        users: users,
      );

      debugPrint("Sending Full USP [$paddedCode]: $command");
      await _sendSMS(simNumber, command);
      await addCommandLogs(simNumber, command, "SUCCESS", 1);

      await Future.delayed(delay);
      // }

      // Insert to DB once after all codes are sent
      for (final user in users) {
        await repository.insertUser(user);
      }

      debugPrint(
        "save all users ${users.length} users [$paddedCode]: $command",
      );
      await addCommandLogs(simNumber, "${users.length} users)", "SUCCESS", 1);

      final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
      emit(PanelUserLoaded(updatedUsers));
    } catch (e, stackTrace) {
      debugPrint("Error in sendFullUSPForAllCodes: $e\n$stackTrace");
      await addCommandLogs(simNumber, "FULL_USP_ALL", "FAILED", 1);
      emit(PanelUserError(e.toString()));
    }
  }

  // ─────────────────────────────────────────────────────────────────
  // ADD USERS BULK (single command, auth-aware)
  // ─────────────────────────────────────────────────────────────────
  // Future<void> addUsersBulk(
  //   String simNumber,
  //   List<PanelUserModel> users,
  // ) async {
  //   try {
  //     emit(PanelUserLoading());
  //
  //     final String? code = await _detectCommand(simNumber);
  //
  //     final command = buildUSPCommand(userCode: code, users: users);
  //
  //     debugPrint("Bulk SMS Command: $command");
  //     await _sendSMS(simNumber, command);
  //     await addCommandLogs(simNumber, command, "SUCCESS", 1);
  //
  //     for (final user in users) {
  //       await repository.insertUser(user);
  //     }
  //     await addCommandLogs(
  //       simNumber,
  //       "ADD_USERS_BULK → DB INSERT (${users.length} users)",
  //       "SUCCESS",
  //       1,
  //     );
  //
  //     final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
  //     emit(PanelUserLoaded(updatedUsers));
  //   } catch (e, stackTrace) {
  //     debugPrint("Error in addUsersBulk: $e\n$stackTrace");
  //     await addCommandLogs(simNumber, "ADD_USERS_BULK", "FAILED", 1);
  //     emit(PanelUserError(e.toString()));
  //   }
  // }

  // ─────────────────────────────────────────────────────────────────
  // ADD PANEL USERS BULK (from PanelUserDataReader, no SMS)
  // ─────────────────────────────────────────────────────────────────
  // Future<void> addPanelUsersBulk(
  //   String simNumber,
  //   List<PanelUserDataReader> users,
  // ) async {
  //   try {
  //     emit(PanelUserLoading());
  //     await addCommandLogs(
  //       simNumber,
  //       "ADD_PANEL_USERS_BULK → START (${users.length} users)",
  //       "SEND",
  //       1,
  //     );
  //
  //     for (final user in users) {
  //       await repository.insertUser(user.toModel(simNumber));
  //     }
  //
  //     await addCommandLogs(
  //       simNumber,
  //       "ADD_PANEL_USERS_BULK → DB INSERT (${users.length} users)",
  //       "SUCCESS",
  //       1,
  //     );
  //
  //     final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
  //     emit(PanelUserLoaded(updatedUsers));
  //   } catch (e, stackTrace) {
  //     debugPrint("Error in addPanelUsersBulk: $e\n$stackTrace");
  //     await addCommandLogs(simNumber, "ADD_PANEL_USERS_BULK", "FAILED: $e", 1);
  //     emit(PanelUserError(e.toString()));
  //   }
  // }
  Future<void> addPanelUsersBulk(
    String simNumber,
    List<PanelUserDataReader> users, {
    required int getCode, // windowStart, e.g. from ParsedUSPData.code
  }) async {
    try {
      emit(PanelUserLoading());
      await addCommandLogs(
        simNumber,
        "ADD_PANEL_USERS_BULK → START (${users.length} users)",
        "SEND",
        1,
      );

      // Insert users, capturing DB row ids in slot order (0..4).
      final List<int?> slotIds = List.filled(5, null);
      for (int i = 0; i < users.length && i < 5; i++) {
        final insertedId = await repository.insertUser(
          users[i].toModel(simNumber),
        );
        slotIds[i] = insertedId;
      }

      // Record which main-table rows this GET code currently maps to.
      print('getcode data is $getCode');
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

      await addCommandLogs(
        simNumber,
        "ADD_PANEL_USERS_BULK → DB INSERT (${users.length} users)",
        "SUCCESS",
        1,
      );

      final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
      emit(PanelUserLoaded(updatedUsers));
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
      await addCommandLogs(simNumber, "ADD_PANEL_USERS_BULK", "FAILED: $e", 1);
      emit(PanelUserError(e.toString()));
    }
  }

  // ─────────────────────────────────────────────────────────────────
  // DELETE USER
  // ─────────────────────────────────────────────────────────────────
  Future<void> deleteUser(String simNumber, int id) async {
    debugPrint("deleteUser called — id: $id, simNumber: $simNumber");

    try {
      emit(PanelUserLoading());
      await addCommandLogs(simNumber, "DELETE_USER id=$id", "SEND", 1);

      await repository.deleteUser(id);
      debugPrint("User deleted from DB");

      await addCommandLogs(simNumber, "DELETE_USER id=$id", "SUCCESS", 1);

      final users = await repository.getAllUsersBySimNumber(simNumber);
      debugPrint("Reloaded users after delete: ${users.length}");

      emit(PanelUserLoaded(users));
    } catch (e, stackTrace) {
      debugPrint("Error in deleteUser: $e\n$stackTrace");
      await addCommandLogs(simNumber, "DELETE_USER id=$id", "FAILED: $e", 1);
      emit(PanelUserError(e.toString()));
    }
  }

  Future<void> clearAllUsers() async {
    try {
      await repository.clearAll();
      debugPrint("User deleted from DB");
    } catch (e, stackTrace) {
      debugPrint("Error in deleteUser: $e\n$stackTrace");

      emit(PanelUserError(e.toString()));
    }
  }
}

// import 'package:another_telephony/telephony.dart';
// import 'package:di_cqur/utils/panel_user_data_reader.dart';
// import 'package:flutter/foundation.dart';
// import 'package:bloc/bloc.dart';
// import 'package:permission_handler/permission_handler.dart';
// import '../../constaints/dropdowns_list.dart';
// import '../../db/db_model/command_log_model.dart';
// import '../../db/db_model/settings_model/panel_user_model.dart';
// import '../../repository/panel_user_repository.dart';
// import '../../repository/sim_details_repo.dart';
// import '../../repository/site_repo.dart';
// import '../../repository/user_repo.dart';
// import '../command_log/command_log_cubit.dart';
//
// part 'panel_user_setting_state.dart';
//
// class PanelUserCubit extends Cubit<PanelUserState> {
//   final PanelUserRepository repository = PanelUserRepository();
//   final Telephony _telephony = Telephony.instance;
//   final UserRepository userRepository = UserRepository();
//   final SiteRepository siteRepository = SiteRepository();
//   final SimDetailRepository simDetailRepository = SimDetailRepository();
//   final CommandLogCubit commandLogCubit;
//   PanelUserCubit(this.commandLogCubit) : super(PanelUserInitial());
//
//   /* ---------------- LOAD USERS ---------------- */
//   Future<void> addCommandLogs(
//     String phoneNo,
//     String command,
//     String status,
//     int userId,
//   ) async {
//     commandLogCubit.addLog(
//       CommandLog(
//         userId: 1,
//         phoneNo: phoneNo,
//         command: command,
//         sentAt: DateTime.now().toIso8601String(),
//         status: status,
//       ),
//     );
//   }
//
//   Future<void> loadUsers(String simNumber) async {
//     debugPrint("loadUsers called with simNumber: $simNumber");
//
//     try {
//       emit(PanelUserLoading());
//       debugPrint("Loading users from DB...");
//
//       final users = await repository.getAllUsersBySimNumber(simNumber);
//
//       debugPrint("Users loaded successfully");
//       debugPrint("Total users: ${users.length}");
//       debugPrint("Users data: $users");
//
//       emit(PanelUserLoaded(users));
//     } catch (e, stackTrace) {
//       debugPrint("Error in loadUsers: $e");
//       debugPrint("StackTrace: $stackTrace");
//
//       emit(PanelUserError(e.toString()));
//     }
//   }
//
//   /* ---------------- ADD USER ---------------- */
//   Future<bool> _hasPermission() async {
//     return await _telephony.requestPhoneAndSmsPermissions ?? false;
//   }
//
//   Future<bool> _hasSmsPermission() async {
//     final sms = await Permission.sms.status;
//     final phone = await Permission.phone.status;
//     return sms.isGranted && phone.isGranted;
//   }
//   //------------------------------------------------------------*/
//
//   Future<void> _sendSMS(String phoneNo, String command) async {
//     if (!await _hasSmsPermission()) return;
//     await addCommandLogs(phoneNo, command, "SEND", 1);
//     await _telephony.sendSms(
//       to: phoneNo,
//       message: command,
//       //statusListener: _smsStatusListener,
//     );
//   }
//   /// Sends "USP {code}" for every code in [DropdownsList.panelUserCodes]
// // ─────────────────────────────────────────────────────────────────
//   // 1. TEST USP — sends "TEST USP 00", "TEST USP 01" ... "TEST USP 09"
//   // ─────────────────────────────────────────────────────────────────
//   Future<void> sendTestUSPForAllCodes({
//     required String simNumber,
//     Duration delay = const Duration(milliseconds: 800),
//   }) async {
//     try {
//       emit(PanelUserLoading());
//
//       for (final int code in DropdownsList.panelUserCodes) {
//         final String paddedCode = code.toString().padLeft(2, '0');
//         final String command = "TEST USP $paddedCode";
//
//         debugPrint("Sending TEST USP [$paddedCode]: $command");
//         await _sendSMS(simNumber, command);
//         await Future.delayed(delay);
//       }
//
//       final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
//       emit(PanelUserLoaded(updatedUsers));
//     } catch (e, stackTrace) {
//       debugPrint("Error in sendTestUSPForAllCodes: $e");
//       debugPrint("StackTrace: $stackTrace");
//       emit(PanelUserError(e.toString()));
//     }
//   }
//
//   // ─────────────────────────────────────────────────────────────────
//   // 2. FULL USP — sends "USP 00,Vijay,8448990237,1,1%..." for each code
//   //    Reuses your existing buildUSPCommand, just pads the index
//   // ─────────────────────────────────────────────────────────────────
//   Future<void> sendFullUSPForAllCodes({
//     required String simNumber,
//     required List<PanelUserModel> users,
//     Duration delay = const Duration(milliseconds: 800),
//   }) async {
//     try {
//       emit(PanelUserLoading());
//
//       for (final int code in DropdownsList.panelUserCodes) {
//         final String paddedCode = code.toString().padLeft(2, '0');
//
//         // buildUSPCommand already handles the "USP {code}," prefix
//         final String command = buildUSPCommand(
//           userCode: paddedCode,
//           users: users,
//         );
//
//         debugPrint("Sending Full USP [$paddedCode]: $command");
//         await _sendSMS(simNumber, command);
//
//         for (final user in users) {
//           await repository.insertUser(user);
//         }
//
//         await Future.delayed(delay);
//       }
//
//       final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
//       emit(PanelUserLoaded(updatedUsers));
//     } catch (e, stackTrace) {
//       debugPrint("Error in sendFullUSPForAllCodes: $e");
//       debugPrint("StackTrace: $stackTrace");
//       emit(PanelUserError(e.toString()));
//     }
//   }
//   String buildUSPCommand({
//     String? userCode,
//     required List<PanelUserModel> users,
//   }) {
//     final buffer = StringBuffer();
//     if (userCode != null) {
//       buffer.write("USP $userCode,");
//     } else {
//       buffer.write("USP ");
//     }
//
//     for (final user in users) {
//       if (user.phoneNo.isEmpty) continue;
//
//       buffer.write(
//         "${user.name ?? ''},"
//         "${user.phoneNo},"
//         "${user.userTypeIndex ?? 0},"
//         "${user.receiverGroup ?? '0'}%",
//       );
//     }
//
//     return buffer.toString();
//   }
//
//   Future<String?> _detectCommand(String phoneNo) async {
//     final user = await userRepository.getFirstUser();
//     final site = await siteRepository.getByPhone(phoneNo);
//
//     if (site == null || site.simNumber == null) {
//       return null;
//     }
//
//     final protectionMode = (site.smsProtocolType ?? '').toLowerCase();
//     final int panelPin = int.tryParse(site.panelPin ?? '') ?? 00;
//
//     // User ID PIN
//     // int userIdPin = 00;
//     // if (user?.userId != null) {
//     //   userIdPin = int.tryParse(user!.userId.toString()) ?? 00;
//     // }
//     String userIdPin = "00";
//
//     if (user?.userId != null) {
//       userIdPin = user!.userId.toString().padLeft(2, '0');
//     }
//     final requiresPin = protectionMode == 'id-passcode';
//     final passcodeMode = protectionMode == 'passcode';
//
//     if (requiresPin) {
//       return panelPin.toString();
//     }
//
//     if (passcodeMode) {
//       // Combine userIdPin + panelPin (example: 12 + 1234 → 121234)
//       return '$userIdPin$panelPin'; //);int.tryParse(
//     }
//
//     // Default case
//     return null;
//   }
//   Future<void> addPanelUsersBulk(
//       String simNumber,
//       List<PanelUserDataReader> users,
//       // String userCode,
//       ) async {
//     try {
//       emit(PanelUserLoading());
//
//       for (final user in users) {
//         await repository.insertUser(user.toModel(simNumber));
//       }
//
//       final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
//
//       emit(PanelUserLoaded(updatedUsers));
//     } catch (e, stackTrace) {
//       debugPrint("Error in addUsersBulk: $e");
//       debugPrint("StackTrace: $stackTrace");
//       emit(PanelUserError(e.toString()));
//     }
//   }
//   Future<void> addUsersBulk(
//     String simNumber,
//     List<PanelUserModel> users,
//     // String userCode,
//   ) async {
//     try {
//       emit(PanelUserLoading());
//       final String? id = await _detectCommand(simNumber);
//       final command = buildUSPCommand(userCode: id, users: users);
//
//       debugPrint("Bulk SMS Command: $command");
//
//       await _sendSMS(simNumber, command);
//
//       for (final user in users) {
//         await repository.insertUser(user);
//       }
//
//       final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
//
//       emit(PanelUserLoaded(updatedUsers));
//     } catch (e, stackTrace) {
//       debugPrint("Error in addUsersBulk: $e");
//       debugPrint("StackTrace: $stackTrace");
//       emit(PanelUserError(e.toString()));
//     }
//   }
//
//   // Future<void> addUser(
//   //   String simNumber,
//   //   PanelUserModel user,
//   //   //String userCode,   //take from UI
//   // ) async {
//   //   debugPrint("addUser called");
//   //   debugPrint("simNumber: $simNumber");
//   //   debugPrint("user: $user");
//   //
//   //   try {
//   //     emit(PanelUserLoading());
//   //     final id = _detectCommand(simNumber);
//   //     // Build command for single user (wrap in list)
//   //     final command = buildUSPCommand(
//   //       userCode: id.toString(),
//   //       users: [user], // FIXED
//   //     );
//   //
//   //     debugPrint("Sending SMS: $command");
//   //
//   //     await _sendSMS(simNumber, command); // await added
//   //
//   //     await repository.insertUser(user);
//   //     debugPrint("User inserted into DB");
//   //
//   //     final updatedUsers = await repository.getAllUsersBySimNumber(simNumber);
//   //
//   //     emit(PanelUserLoaded(updatedUsers));
//   //   } catch (e, stackTrace) {
//   //     debugPrint("Error in addUser: $e");
//   //     debugPrint("StackTrace: $stackTrace");
//   //     emit(PanelUserError(e.toString()));
//   //   }
//   // }
//
//   /* ---------------- DELETE USER ---------------- */
//
//   Future<void> deleteUser(String simNumber, int id) async {
//     debugPrint(" deleteUser called");
//     debugPrint(" simNumber: $simNumber");
//     debugPrint(" deleting id: $id");
//
//     try {
//       emit(PanelUserLoading());
//
//       await repository.deleteUser(id);
//       debugPrint("User deleted from DB");
//
//       final users = await repository.getAllUsersBySimNumber(simNumber);
//       debugPrint(" Reloaded users after delete");
//       debugPrint(" Total users now: ${users.length}");
//
//       emit(PanelUserLoaded(users));
//     } catch (e, stackTrace) {
//       debugPrint("Error in deleteUser: $e");
//       debugPrint("StackTrace: $stackTrace");
//
//       emit(PanelUserError(e.toString()));
//     }
//   }
// }
