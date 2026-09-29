import 'package:flutter/material.dart';

class CustomBottomNavigationBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;

  const CustomBottomNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final items = <_NavItem>[
      const _NavItem(
        icon: Icons.device_hub_outlined,
        activeIcon: Icons.device_hub_rounded,
        label: 'Device',
      ),
      const _NavItem(
        icon: Icons.alarm_add_outlined,
        activeIcon: Icons.alarm_rounded,
        label: 'Alarms',
      ),

      // Add more items here
      // const _NavItem(
      //   icon: Icons.health_and_safety_outlined,
      //   activeIcon: Icons.health_and_safety_rounded,
      //   label: 'Health',
      // ),
      // const _NavItem(
      //   icon: Icons.settings_outlined,
      //   activeIcon: Icons.settings_rounded,
      //   label: 'Settings',
      // ),
    ];

    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.center,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: cs.outlineVariant.withValues(alpha: 0.35),
            ),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withValues(alpha: 0.09),
                blurRadius: 20,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(items.length, (index) {
              return _NavItemButton(
                item: items[index],
                selected: selectedIndex == index,
                colors: cs,
                onTap: () => onItemTapped(index),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItemButton extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final ColorScheme colors;
  final VoidCallback onTap;

  const _NavItemButton({
    required this.item,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(25),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(25),
        splashColor: colors.primary.withValues(alpha: 0.08),
        highlightColor: colors.primary.withValues(alpha: 0.04),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,

          // Selected item thoda bada,
          // unselected item compact.
          padding: EdgeInsets.symmetric(
            horizontal: selected ? 20 : 15,
            vertical: 10,
          ),

          decoration: BoxDecoration(
            color: selected
                ? colors.primary.withValues(alpha: 0.10)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),

          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, animation) {
                  return ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  );
                },
                child: Icon(
                  selected ? item.activeIcon : item.icon,
                  key: ValueKey(selected),
                  size: selected ? 25 : 23,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
              ),

              const SizedBox(width: 7),

              Text(
                item.label,
                style: TextStyle(
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                  fontSize: selected ? 13.5 : 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
