import 'package:di_cqur/core/utils/app_exports.dart';

class AppFormField extends StatelessWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hintText;
  final IconData? icon;
  final IconData? prefixIcon;
  final Widget? prefixWidget;
  final Widget? suffixIcon;
  final EdgeInsetsGeometry? margin;
  final bool isRequired;
  final bool obscureText;
  final VoidCallback? onToggleVisibility;
  final TextEditingController? matchController;
  final String matchErrorMessage;
  final String requiredErrorMessage;
  final int maxLines;
  final int minLines;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final ValueChanged<String>? onFieldSubmitted;
  final bool readOnly;
  final bool enabled;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final TextCapitalization? textCapitalization;
  final int? maxLength;
  final bool showCounter;
  final EdgeInsetsGeometry? contentPadding;
  final double borderRadius;
  final Color? fillColor;
  final TextStyle? style;

  const AppFormField({
    super.key,
    this.controller,
    this.label,
    this.hintText,
    this.icon,
    this.prefixIcon,
    this.prefixWidget,
    this.suffixIcon,
    this.margin,
    this.isRequired = false,
    this.obscureText = false,
    this.onToggleVisibility,
    this.matchController,
    this.matchErrorMessage = 'Passwords do not match',
    this.requiredErrorMessage = 'Required field',
    this.maxLines = 1,
    this.minLines = 1,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.onTap,
    this.onFieldSubmitted,
    this.readOnly = false,
    this.enabled = true,
    this.focusNode,
    this.textInputAction,
    this.textCapitalization,
    this.maxLength,
    this.showCounter = false,
    this.contentPadding,
    this.borderRadius = 12,
    this.fillColor,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final effectiveCapitalization = textCapitalization ??
        (keyboardType == TextInputType.emailAddress ||
                keyboardType == TextInputType.phone ||
                keyboardType == TextInputType.number ||
                keyboardType == TextInputType.visiblePassword
            ? TextCapitalization.none
            : TextCapitalization.words);

    final effectiveAction = textInputAction ??
        (maxLines > 1 ? TextInputAction.newline : TextInputAction.next);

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

    Widget? resolvedSuffix;
    if (suffixIcon != null) {
      resolvedSuffix = suffixIcon;
    } else if (onToggleVisibility != null) {
      resolvedSuffix = IconButton(
        splashRadius: 20,
        icon: Icon(
          obscureText
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          size: 19,
          color: scheme.onSurfaceVariant.commonOpacity(0.65),
        ),
        onPressed: onToggleVisibility,
      );
    }

    String? effectiveLabelText;
    if (label != null && label!.isNotEmpty) {
      effectiveLabelText = isRequired ? '$label *' : label;
    }

    final field = TextFormField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      minLines: minLines,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textCapitalization: effectiveCapitalization,
      textInputAction: effectiveAction,
      onChanged: onChanged,
      onTap: onTap,
      onFieldSubmitted: onFieldSubmitted,
      readOnly: readOnly,
      enabled: enabled,
      style: style ??
          TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
      decoration: InputDecoration(
        labelText: effectiveLabelText,
        hintText: hintText,
        counterText: showCounter ? null : '',
        prefixIcon: resolvedPrefix,
        prefixIconConstraints: const BoxConstraints(
          minWidth: 46,
          minHeight: 46,
        ),
        suffixIcon: resolvedSuffix,
        filled: true,
        fillColor: fillColor ??
            scheme.surfaceContainerHighest.commonOpacity(0.22),
        contentPadding: contentPadding ??
            const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 13,
            ),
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
          borderSide: BorderSide(
            color: scheme.error.commonOpacity(0.55),
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(
            color: scheme.error,
            width: 1.2,
          ),
        ),
        errorStyle: TextStyle(
          fontSize: 9.5,
          color: scheme.error,
          fontWeight: FontWeight.w500,
        ),
      ),
      validator: (value) {
        if (isRequired && (value == null || value.trim().isEmpty)) {
          return requiredErrorMessage;
        }

        if (validator != null) {
          final result = validator!(value);
          if (result != null) {
            return result;
          }
        }

        if (matchController != null && value != matchController!.text) {
          return matchErrorMessage;
        }

        return null;
      },
    );

    if (margin != null) {
      return Padding(padding: margin!, child: field);
    }

    return field;
  }
}
