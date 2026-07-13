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
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return BottomNavigationBar(
      currentIndex: selectedIndex,
      onTap: onItemTapped,
      type: BottomNavigationBarType.fixed,
      showUnselectedLabels: true,

      // 🔹 Theme-aware colors
      selectedItemColor: cs.primary,
      unselectedItemColor: cs.onSurfaceVariant,
      backgroundColor: cs.surface,

      // 🔹 Theme-aware text styles
      selectedLabelStyle: theme.textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelStyle: theme.textTheme.labelSmall,

      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.device_hub_outlined),
          activeIcon: Icon(Icons.device_hub),
          label: 'Device',
        ),
         BottomNavigationBarItem(
          icon: Icon(Icons.alarm_add_outlined),
          activeIcon: Icon(Icons.alarm),
          label: 'Alarms',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.health_and_safety_outlined),
          activeIcon: Icon(Icons.health_and_safety),
          label: 'Health',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.settings_outlined),
          activeIcon: Icon(Icons.settings),
          label: 'Settings',
        ),
      ],
    );
  }
}


// import 'package:flutter/material.dart';
//
// class CustomBottomNavigationBar extends StatelessWidget {
//   final int selectedIndex;
//   final Function(int) onItemTapped;
//
//   const CustomBottomNavigationBar({
//     super.key,
//     required this.selectedIndex,
//     required this.onItemTapped,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return BottomNavigationBar(
//       items: const <BottomNavigationBarItem>[
//         // BottomNavigationBarItem(
//         //   icon: Icon(Icons.home_outlined),
//         //   activeIcon: Icon(Icons.home),
//         //   label: 'Home',
//         // ),
//         BottomNavigationBarItem(
//           icon: Icon(Icons.device_hub_outlined),
//           activeIcon: Icon(Icons.device_hub),
//           label: 'Device',
//         ),
//         // BottomNavigationBarItem(
//         //   icon: Icon(Icons.alarm_add_outlined),
//         //   activeIcon: Icon(Icons.alarm),
//         //   label: 'Alarms',
//         // ),
//         BottomNavigationBarItem(
//           icon: Icon(Icons.health_and_safety_outlined),
//           activeIcon: Icon(Icons.health_and_safety),
//           label: 'Health',
//         ),
//         BottomNavigationBarItem(
//           icon: Icon(Icons.settings_outlined),
//           activeIcon: Icon(Icons.settings),
//           label: 'Settings',
//         ),
//       ],
//       currentIndex: selectedIndex,
//       selectedItemColor: Theme.of(context).colorScheme.primary,
//       unselectedItemColor: Colors.grey,
//       showUnselectedLabels: true,
//       type: BottomNavigationBarType.fixed,
//       onTap: onItemTapped,
//     );
//   }
// }