import 'package:di_cqur/core/utils/app_exports.dart';

class AppDropdownInput<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final Widget Function(T) itemBuilder;
  final IconData? prefixIcon;
  final IconData? icon;
  final Widget? prefixWidget;
  final String? hintText;
  final String? Function(T?)? validator;
  final bool isRequired;
  final bool enabled;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? contentPadding;
  final Color? fillColor;

  const AppDropdownInput({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.itemBuilder,
    this.prefixIcon,
    this.icon,
    this.prefixWidget,
    this.hintText,
    this.validator,
    this.isRequired = false,
    this.enabled = true,
    this.borderRadius = 14,
    this.margin = const EdgeInsets.only(bottom: 16),
    this.contentPadding,
    this.fillColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final T? safeValue = (value != null && items.contains(value))
        ? value
        : null;

    final effectiveIcon = icon ?? prefixIcon;
    Widget? resolvedPrefix;
    if (prefixWidget != null) {
      resolvedPrefix = prefixWidget;
    } else if (effectiveIcon != null) {
      resolvedPrefix = Padding(
        padding: const EdgeInsets.only(left: 4, right: 4),
        child: Icon(
          effectiveIcon,
          size: 19,
          color: scheme.primary.commonOpacity(0.70),
        ),
      );
    }

    final String effectiveLabelText = isRequired ? '$label *' : label;

    final dropdownField = DropdownButtonFormField<T>(
      initialValue: safeValue,
      validator: validator,
      onChanged: enabled ? onChanged : null,
      isExpanded: true,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        color: scheme.onSurfaceVariant.commonOpacity(0.70),
        size: 20,
      ),
      dropdownColor: scheme.surface,
      menuMaxHeight: 320,
      borderRadius: BorderRadius.circular(borderRadius),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      decoration: InputDecoration(
        labelText: effectiveLabelText,
        hintText: hintText,
        prefixIcon: resolvedPrefix,
        prefixIconConstraints: const BoxConstraints(
          minWidth: 46,
          minHeight: 46,
        ),
        filled: true,
        fillColor:
            fillColor ?? scheme.surfaceContainerHighest.commonOpacity(0.22),
        contentPadding:
            contentPadding ??
            const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: scheme.onSurfaceVariant.commonOpacity(0.65),
        ),
        hintStyle: TextStyle(
          fontSize: 11,
          color: scheme.onSurfaceVariant.commonOpacity(0.40),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(
            color: scheme.outlineVariant.commonOpacity(0.30),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(
            color: scheme.outlineVariant.commonOpacity(0.30),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(
            color: scheme.primary.commonOpacity(0.70),
            width: 1.2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(color: scheme.error.commonOpacity(0.55)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(color: scheme.error, width: 1.2),
        ),
        errorStyle: TextStyle(
          fontSize: 9.5,
          color: scheme.error,
          fontWeight: FontWeight.w500,
        ),
      ),
      items: items
          .map(
            (item) =>
                DropdownMenuItem<T>(value: item, child: itemBuilder(item)),
          )
          .toList(),
    );

    if (margin != null) {
      return Padding(padding: margin!, child: dropdownField);
    }

    return dropdownField;
  }
}
