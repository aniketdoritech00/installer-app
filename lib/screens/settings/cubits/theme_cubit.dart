import 'package:di_cqur/core/utils/app_exports.dart';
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
