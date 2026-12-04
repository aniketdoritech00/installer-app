import 'package:material_ui/material_ui.dart';
import 'package:di_cqur/core/widgets/common_container.dart';

class SettingsTileItem extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData leadingIcon;
  final Color? iconColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;

  const SettingsTileItem({
    super.key,
    required this.title,
    this.subtitle,
    required this.leadingIcon,
    this.iconColor,
    this.trailing,
    this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveIconColor = iconColor ?? theme.colorScheme.primary;

    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          leading: CommonContainer(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: effectiveIconColor.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(
              leadingIcon,
              color: effectiveIconColor,
              size: 20,
            ),
          ),
          title: Text(
            title,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: subtitle != null
              ? Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              : null,
          trailing: trailing ??
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
          onTap: onTap,
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 52,
            endIndent: 12,
            color: theme.colorScheme.outlineVariant.withAlpha(40),
          ),
      ],
    );
  }
}
