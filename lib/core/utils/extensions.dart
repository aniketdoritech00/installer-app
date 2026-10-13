import 'package:di_cqur/core/utils/app_exports.dart';

extension ColorOpacityExtension on Color {
  Color commonOpacity(num value) {
    assert(value >= 0.0 && value <= 1.0);
    return withValues(alpha: value.toDouble());
  }
}

extension DimensionsExtension on num {
  /// Height
  SizedBox get verticalSpace => SizedBox(height: toDouble());

  /// Width
  SizedBox get horizontalSpace => SizedBox(width: toDouble());

  /// Radius
  BorderRadius get radius => BorderRadius.circular(toDouble());

  /// EdgeInsets
  EdgeInsets get all => EdgeInsets.all(toDouble());

  EdgeInsets get horizontal => EdgeInsets.symmetric(horizontal: toDouble());

  EdgeInsets get vertical => EdgeInsets.symmetric(vertical: toDouble());
}

extension SnackBarExtension on BuildContext {
  void showSuccess(String message) {
    CustomSnackBar.showSuccess(this, message: message);
  }

  void showError(String? message) {
    CustomSnackBar.showError(this, message: message ?? 'Something went wrong');
  }

  void showWarning(String message) {
    CustomSnackBar.showWarning(this, message: message);
  }

  void showInfo(String message) {
    CustomSnackBar.showInfo(this, message: message);
  }
}

extension NavigationExtension on BuildContext {
  /// Standard page transition duration: 320ms, reverse: 260ms, curve: easeOutCubic
  static const Duration defaultDuration = Duration(milliseconds: 320);
  static const Duration defaultReverseDuration = Duration(milliseconds: 260);
  static const Curve defaultCurve = Curves.easeOutCubic;

  /// Push a screen with standard rightToLeftWithFade page transition
  Future<T?> pushScreen<T>(
    Widget screen, {
    RouteSettings? settings,
    bool rootNavigator = false,
    Duration duration = defaultDuration,
    Duration reverseDuration = defaultReverseDuration,
    Curve curve = defaultCurve,
  }) {
    return Navigator.of(this, rootNavigator: rootNavigator).push<T>(
      PageTransition<T>(
        type: PageTransitionType.rightToLeftWithFade,
        curve: curve,
        duration: duration,
        reverseDuration: reverseDuration,
        settings: settings,
        child: screen,
      ),
    );
  }

  /// Alias for pushScreen
  Future<T?> pushTransition<T>(
    Widget screen, {
    RouteSettings? settings,
    bool rootNavigator = false,
    Duration duration = defaultDuration,
    Duration reverseDuration = defaultReverseDuration,
    Curve curve = defaultCurve,
  }) {
    return pushScreen<T>(
      screen,
      settings: settings,
      rootNavigator: rootNavigator,
      duration: duration,
      reverseDuration: reverseDuration,
      curve: curve,
    );
  }

  /// Push replacement of a screen with standard rightToLeftWithFade page transition
  Future<T?> pushReplacementScreen<T, TO>(
    Widget screen, {
    TO? result,
    RouteSettings? settings,
    bool rootNavigator = false,
    Duration duration = defaultDuration,
    Duration reverseDuration = defaultReverseDuration,
    Curve curve = defaultCurve,
  }) {
    return Navigator.of(this, rootNavigator: rootNavigator)
        .pushReplacement<T, TO>(
      PageTransition<T>(
        type: PageTransitionType.rightToLeftWithFade,
        curve: curve,
        duration: duration,
        reverseDuration: reverseDuration,
        settings: settings,
        child: screen,
      ),
      result: result,
    );
  }

  /// Push and remove until with standard rightToLeftWithFade page transition
  Future<T?> pushAndRemoveUntilScreen<T>(
    Widget screen,
    RoutePredicate predicate, {
    RouteSettings? settings,
    bool rootNavigator = false,
    Duration duration = defaultDuration,
    Duration reverseDuration = defaultReverseDuration,
    Curve curve = defaultCurve,
  }) {
    return Navigator.of(this, rootNavigator: rootNavigator)
        .pushAndRemoveUntil<T>(
      PageTransition<T>(
        type: PageTransitionType.rightToLeftWithFade,
        curve: curve,
        duration: duration,
        reverseDuration: reverseDuration,
        settings: settings,
        child: screen,
      ),
      predicate,
    );
  }
}

