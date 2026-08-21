import 'package:di_cqur/ui/screens/show_panel_user/show_panel_user_list.dart';
import 'package:di_cqur/shared_preference/app_preferences.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../cubits/panel_user_setting/panel_user_setting_cubit.dart';
import '../utils/country_code_cleaner.dart';
import '../utils/panel_user_data_reader.dart';

class PanelUserData {
  void panelUserData(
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
      final senderNumber = cleanPhoneNumber(phone);

      // --- Notify UI for highlight & Persist ---
      if (parsed.code.isNotEmpty) {
        final windowStart = int.tryParse(parsed.code) ?? 0;
        final groupIndex = windowStart ~/ 5;
        final updatedTime = DateFormat('hh:mm a').format(DateTime.now());

        await AppPreferences.addUpdatedUserGroup(senderNumber, groupIndex, {
          'time': updatedTime,
          'lastUserIndex': windowStart,
        });

        PanelUserUpdateService().notifyUserUpdated(
          userIndex: windowStart,
          updatedTime: updatedTime,
          simNumber: senderNumber,
        );
      }

      // 3. Trace bulk database insertion conditions
      if (parsed.code.isNotEmpty) {
        if (panelUserCubit != null) {
          final getCode = int.tryParse(parsed.code) ?? 0;
          debugPrint(
            "Code is valid and Cubit is available. Initiating addPanelUsersBulk...",
          );
          await panelUserCubit.addPanelUsersBulk(
            senderNumber,
            parsed.users,
            getCode: getCode,
          );
          debugPrint("addPanelUsersBulk completed successfully.");
        } else {
          debugPrint(
            "Warning: parsed.code is valid, but panelUserCubit is NULL. Skipping bulk add.",
          );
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
    }

    debugPrint("=== [PanelUserData] Method Finished ===");
  }
}
