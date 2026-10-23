import 'package:di_cqur/core/utils/app_exports.dart';

extension ThemeExtension on BuildContext {
  ThemeData get theme => Theme.of(this);

  ColorScheme get colors => theme.colorScheme;

  Divider divider({
    double? height,
    double? thickness,
    double? indent,
    double? endIndent,
    double opacity = 0.5,
    double? radius,
  }) {
    return Divider(
      height: height ?? 1,
      thickness: thickness ?? 1,
      indent: indent,
      endIndent: endIndent,
      radius: BorderRadius.circular(radius ?? 10),
      color: colors.outlineVariant.commonOpacity(opacity),
    );
  }
}
