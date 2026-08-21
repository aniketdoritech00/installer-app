import 'package:di_cqur/utils/app_exports.dart';

extension ColorOpacityExtension on Color {
  Color commonOpacity(double value) {
    assert(value >= 0.0 && value <= 1.0);
    return withValues(alpha: value);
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
