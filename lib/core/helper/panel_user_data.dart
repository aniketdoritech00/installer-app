import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/panel_user_data_reader.dart';
import 'package:di_cqur/data/models/panel_code_window_map_model.dart';
import 'package:di_cqur/screens/panel_users/penal_user/cubits/panel_user_setting_cubit.dart';
import 'package:di_cqur/screens/panel_users/repositories/panel_code_window_repo.dart';
import 'package:di_cqur/screens/panel_users/repositories/panel_user_repository.dart';
import 'package:di_cqur/screens/panel_users/services/panel_user_update_service.dart';
import 'package:intl/intl.dart' as intl;

class PanelUserData {
  Future<void> panelUserData(
    String body,
    String phone, {
    PanelUserCubit? panelUserCubit,
  }) async {
    // 1. Trace function entry and arguments
    debugPrint("=== [PanelUserData] Method Started ===");
    debugPrint("Incoming Phone: $phone");
    debugPrint("Incoming Body String: $body");
    debugPrint("Cubit Provided: ${panelUserCubit != null}");

    try {
      // 2. Trace parsing execution
      debugPrint("Attempting to parse USP Data...");
      final parsed = parseUSPData(body);

      debugPrint("--- Parsing Completed ---");
      debugPrint("Parsed Code: '${parsed.code}'");
      debugPrint("Parsed Users Count: ${parsed.users.length}");
      final senderNumber = AppUtils.cleanPhoneNumber(phone);

      // 3. Persist to Database (Directly for Background reliability)
      var usersPersisted = false;
      if (parsed.code.isNotEmpty) {
        final getCode = int.tryParse(parsed.code) ?? 0;
        // senderNumber is already defined above

        try {
          final PanelUserRepository userRepo = PanelUserRepository();
          final PanelCodeWindowRepository windowRepo =
              PanelCodeWindowRepository();

          // Insert users, capturing DB row ids in slot order (0..4).
          final List<int?> slotIds = List.filled(5, null);
          for (int i = 0; i < parsed.users.length && i < 5; i++) {
            final insertedId = await userRepo.insertUser(
              parsed.users[i].toModel(senderNumber),
            );
            slotIds[i] = insertedId;
          }

          // Record window mapping
          await windowRepo.upsertWindow(
            PanelCodeWindowMap(
              panelSimNumber: senderNumber,
              getCode: getCode,
              slot0UserId: slotIds[0],
              slot1UserId: slotIds[1],
              slot2UserId: slotIds[2],
              slot3UserId: slotIds[3],
              slot4UserId: slotIds[4],
              updatedAt: DateTime.now().toIso8601String(),
            ),
          );
          usersPersisted = parsed.users.isNotEmpty;
          debugPrint(
            "✅ Panel users & window mapping saved to DB for $senderNumber",
          );
        } catch (e) {
          debugPrint("❌ Failed to save panel users to DB: $e");
          rethrow;
        }

        // Mark and open groups only after their user records have been persisted.
        if (usersPersisted) {
          final updatedTime = intl.DateFormat('hh:mm a').format(DateTime.now());
          final usersByGroup = <int, List<int>>{};
          for (final user in parsed.users) {
            if (user.panelCode < 0 || user.panelCode >= 50) continue;
            final groupIndex = user.panelCode ~/ 5;
            usersByGroup.putIfAbsent(groupIndex, () => []).add(user.panelCode);
          }

          for (final entry in usersByGroup.entries) {
            final lastUserIndex = entry.value.last;
            await AppPreferences.addUpdatedUserGroup(senderNumber, entry.key, {
              'time': updatedTime,
              'lastUserIndex': lastUserIndex,
            });
            PanelUserUpdateService().notifyUserUpdated(
              userIndex: lastUserIndex,
              updatedTime: updatedTime,
              simNumber: senderNumber,
            );
          }
        }

        // Notify Cubit if available for immediate UI update
        if (panelUserCubit != null) {
          debugPrint("Cubit is available. Refreshing PanelUserCubit...");
          // We already saved to DB, so we just need the Cubit to reload
          await panelUserCubit.loadUsers(senderNumber);
        }
      } else {
        debugPrint("Notice: parsed.code is EMPTY. Skipping bulk insert.");
      }

      // 4. Trace the loop and individual user data
      debugPrint("--- Iterating Parsed Users ---");
      int matchCount = 0;

      for (int i = 0; i < parsed.users.length; i++) {
        final user = parsed.users[i];
        debugPrint(
          "User [$i] Details -> "
          "Name: ${user.name} | "
          "Mobile: ${user.mobile} | "
          "Role: ${user.userRole} | "
          "Group: ${user.receiverGroup}",
        );

        if (user.mobile == phone) {
          matchCount++;
          debugPrint(
            "MATCH FOUND at index [$i]: ${user.name} matches incoming phone $phone",
          );
        }
      }

      debugPrint(
        "--- Iteration Completed. Total phone matches found: $matchCount ---",
      );
    } catch (e, stackTrace) {
      // 5. Catch and print any runtime exceptions
      debugPrint("ERROR in panelUserData processing: $e");
      debugPrint("Stack trace:\n$stackTrace");
      rethrow;
    }

    debugPrint("=== [PanelUserData] Method Finished ===");
  }
}
