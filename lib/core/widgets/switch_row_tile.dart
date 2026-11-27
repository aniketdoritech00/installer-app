import 'package:di_cqur/core/utils/app_exports.dart';

class SwitchRowTile extends StatefulWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;
  final Color? activeColor;
  final Color? inactiveColor;
  final Color? iconColor;
  final bool showBackground;

  const SwitchRowTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
    this.activeColor,
    this.inactiveColor,
    this.iconColor,
    this.showBackground = false,
  });

  @override
  State<SwitchRowTile> createState() => _SwitchRowTileState();
}

class _SwitchRowTileState extends State<SwitchRowTile> {
  bool _isTapped = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final primaryColor = widget.activeColor ?? cs.primary;
    final surfaceColor = cs.surface;
    final borderColor = cs.outlineVariant;
    final textColor = cs.onSurface;
    final subTextColor = cs.onSurfaceVariant;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isTapped = true),
        onTapUp: (_) => setState(() => _isTapped = false),
        onTapCancel: () => setState(() => _isTapped = false),
        onTap: () => widget.onChanged(!widget.value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: _isTapped
                ? primaryColor.commonOpacity(0.08)
                : widget.showBackground
                ? cs.surfaceContainerHighest
                : surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
            boxShadow: theme.brightness == Brightness.light && !_isTapped
                ? [
                    BoxShadow(
                      color: Colors.black.commonOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          child: Row(
            children: [
              if (widget.icon != null)
                CommonContainer(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: primaryColor.commonOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.iconColor ?? primaryColor,
                    size: 22,
                  ),
                ),

              if (widget.icon != null) const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        widget.subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: subTextColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              12.horizontalSpace,
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: widget.value
                      ? primaryColor.commonOpacity(0.15)
                      : cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.value ? 'ON' : 'OFF',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: widget.value ? primaryColor : cs.onSurfaceVariant,
                  ),
                ),
              ),

              12.horizontalSpace,
              AppToggleSwitch(
                value: widget.value,
                onChanged: widget.onChanged,
                activeColor: primaryColor,
                inactiveColor: widget.inactiveColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
