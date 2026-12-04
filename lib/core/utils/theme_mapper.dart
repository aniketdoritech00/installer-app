import 'package:di_cqur/screens/settings/cubits/theme_cubit.dart';
import 'package:material_ui/material_ui.dart';

ThemeMode mapThemeMode(AppThemeMode mode) {
  switch (mode) {
    case AppThemeMode.light:
      return ThemeMode.light;

    case AppThemeMode.dark:
      return ThemeMode.dark;

    case AppThemeMode.system:
      return ThemeMode.system;
  }
}
AppThemeMode mapToAppThemeMode(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.light:
      return AppThemeMode.light;

    case ThemeMode.dark:
      return AppThemeMode.dark;

    case ThemeMode.system:
      return AppThemeMode.system;
  }
}