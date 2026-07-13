// import 'package:bloc/bloc.dart';
// import 'package:flutter/material.dart';
// import 'package:shared_preferences/shared_preferences.dart';
//
// enum AppThemeMode { light, dark }
//
// class ThemeCubit extends Cubit<ThemeMode> {
//   static const String _themeKey = 'user_theme_mode';
//
//   final Brightness systemBrightness;
//
//   ThemeCubit(this.systemBrightness) : super(ThemeMode.light) {
//     _loadTheme();
//   }
//
//   /// Load saved theme OR detect system theme first time
//   Future<void> _loadTheme() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final String? themeName = prefs.getString(_themeKey);
//
//       if (themeName != null) {
//         /// User already selected theme
//         if (themeName == AppThemeMode.light.name) {
//           emit(ThemeMode.light);
//         } else if (themeName == AppThemeMode.dark.name) {
//           emit(ThemeMode.dark);
//         }
//       } else {
//         /// First time → Detect system theme
//         if (systemBrightness == Brightness.dark) {
//           emit(ThemeMode.dark);
//           await prefs.setString(_themeKey, AppThemeMode.dark.name);
//         } else {
//           emit(ThemeMode.light);
//           await prefs.setString(_themeKey, AppThemeMode.light.name);
//         }
//       }
//     } catch (e) {
//       debugPrint("Theme Loading Error: $e");
//     }
//   }
//
//   /// Change theme manually
//   Future<void> setTheme(AppThemeMode mode) async {
//     final prefs = await SharedPreferences.getInstance();
//
//     await prefs.setString(_themeKey, mode.name);
//
//     if (mode == AppThemeMode.light) {
//       emit(ThemeMode.light);
//     } else {
//       emit(ThemeMode.dark);
//     }
//   }
// }


import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

 enum AppThemeMode { system, light, dark }
///enum AppThemeMode { light, dark }
class ThemeCubit extends Cubit<ThemeMode> {
  static const String _themeKey = 'user_theme_mode';

  // Initialize with system default, then immediately try to load saved preference
  // ThemeCubit() : super(ThemeMode.light) {
  //   _loadTheme();
  // }
  ThemeCubit() : super(ThemeMode.system) {
    _loadTheme();
  }

  /// Loads the theme from Shared Preferences
  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? themeName = prefs.getString(_themeKey);

      if (themeName == AppThemeMode.light.name) {
        emit(ThemeMode.light);
      } else if (themeName == AppThemeMode.dark.name) {
        emit(ThemeMode.dark);
      } else {
        emit(ThemeMode.system);
      }
    } catch (e) {
      // If SharedPreferences fails, we just stay at ThemeMode.system
      debugPrint("Theme Loading Error: $e");
    }
  }

  /// Sets the theme and persists it to disk
  Future<void> setTheme(AppThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();

    // Save to Shared Preferences
    await prefs.setString(_themeKey, mode.name);

    // Update State
    switch (mode) {
      case AppThemeMode.light:
        emit(ThemeMode.light);
        break;
      case AppThemeMode.dark:
        emit(ThemeMode.dark);
        break;
      case AppThemeMode.system:
        emit(ThemeMode.system);
        break;
    }
  }
}

//
// // import 'package:bloc/bloc.dart';
// // import 'package:flutter/material.dart';
//
//
// // import 'package:meta/meta.dart';
// //
// // part 'theme_state.dart';
// //
// // enum AppThemeMode { system, light, dark }
// //
// // class ThemeCubit extends Cubit<ThemeMode> {
// //   ThemeCubit() : super(ThemeMode.system);
// //
// //   void setTheme(AppThemeMode mode) {
// //     switch (mode) {
// //       case AppThemeMode.light:
// //         emit(ThemeMode.light);
// //         break;
// //       case AppThemeMode.dark:
// //         emit(ThemeMode.dark);
// //         break;
// //       case AppThemeMode.system:
// //         emit(ThemeMode.system);
// //         break;
// //     }
// //   }
// // }
