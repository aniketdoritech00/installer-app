import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const Color _seedBlue = Color(0xFF2979FF);
  static const Color _secondaryBlue = Color(0xFF448AFF);

  /// LIGHT THEME (your current design)
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,

    colorScheme: ColorScheme.fromSeed(
      seedColor: _seedBlue,
      primary: _seedBlue,
      secondary: _secondaryBlue,
      brightness: Brightness.light,
    ),

    primaryColor: _seedBlue,
    scaffoldBackgroundColor: Colors.white,

    appBarTheme: const AppBarTheme(
      backgroundColor: _seedBlue,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: _seedBlue,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _seedBlue, width: 2),
      ),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: _seedBlue,
      foregroundColor: Colors.white,
    ),

    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _RightToLeftWithFadeTransitionsBuilder(),
        TargetPlatform.iOS: _RightToLeftWithFadeTransitionsBuilder(),
        TargetPlatform.windows: _RightToLeftWithFadeTransitionsBuilder(),
        TargetPlatform.macOS: _RightToLeftWithFadeTransitionsBuilder(),
        TargetPlatform.linux: _RightToLeftWithFadeTransitionsBuilder(),
      },
    ),
  );

  /// 🌙 DARK THEME (same design, dark-safe)
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,

    colorScheme: ColorScheme.fromSeed(
      seedColor: _seedBlue,
      primary: _seedBlue,
      secondary: _secondaryBlue,
      brightness: Brightness.dark,
    ),

    primaryColor: _seedBlue,
    scaffoldBackgroundColor: const Color(0xFF121212),

    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF121212),
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: _seedBlue,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1E1E1E),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _seedBlue, width: 2),
      ),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: _seedBlue,
      foregroundColor: Colors.white,
    ),

    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _RightToLeftWithFadeTransitionsBuilder(),
        TargetPlatform.iOS: _RightToLeftWithFadeTransitionsBuilder(),
        TargetPlatform.windows: _RightToLeftWithFadeTransitionsBuilder(),
        TargetPlatform.macOS: _RightToLeftWithFadeTransitionsBuilder(),
        TargetPlatform.linux: _RightToLeftWithFadeTransitionsBuilder(),
      },
    ),
  );
}

class _RightToLeftWithFadeTransitionsBuilder extends PageTransitionsBuilder {
  const _RightToLeftWithFadeTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curvedAnimation = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(curvedAnimation),
      child: FadeTransition(
        opacity: curvedAnimation,
        child: child,
      ),
    );
  }
}

