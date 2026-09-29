import 'package:flutter/material.dart';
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
                ? cs.surfaceVariant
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
              /// Icon
              if (widget.icon != null)
                Container(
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

              /// Title + Subtitle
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

              const SizedBox(width: 12),

              /// ON / OFF Badge
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: widget.value
                      ? primaryColor.commonOpacity(0.15)
                      : cs.surfaceVariant,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.value ? 'ON' : 'OFF',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color:
                    widget.value ? primaryColor : cs.onSurfaceVariant,
                  ),
                ),
              ),

              const SizedBox(width: 12),

              /// Switch
              Transform.scale(
                scale: 0.9,
                child: Switch.adaptive(
                  value: widget.value,
                  onChanged: widget.onChanged,
                  // ✅ ON state
                  activeColor: primaryColor,
                  activeTrackColor: primaryColor.commonOpacity(0.5),

                  // ✅ OFF state (important)
                  inactiveThumbColor: cs.onSurfaceVariant,
                  inactiveTrackColor: cs.outline.commonOpacity(0.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}



// import 'package:flutter/material.dart';
//
// class SwitchRowTile extends StatefulWidget {
//   final String title;
//   final String? subtitle;
//   final bool value;
//   final ValueChanged<bool> onChanged;
//   final IconData? icon;
//   final Color? activeColor;
//   final Color? inactiveColor;
//   final Color? iconColor;
//   final bool showBackground;
//
//   const SwitchRowTile({
//     super.key,
//     required this.title,
//     required this.value,
//     required this.onChanged,
//     this.subtitle,
//     this.icon,
//     this.activeColor,
//     this.inactiveColor,
//     this.iconColor,
//     this.showBackground = false,
//   });
//
//   @override
//   State<SwitchRowTile> createState() => _SwitchRowTileState();
// }
//
// class _SwitchRowTileState extends State<SwitchRowTile> {
//   bool _isTapped = false;
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final primaryColor = widget.activeColor ?? theme.colorScheme.primary;
//     final backgroundColor = Colors.white;
//
//     return MouseRegion(
//       cursor: SystemMouseCursors.click,
//       child: GestureDetector(
//         onTapDown: (_) => setState(() => _isTapped = true),
//         onTapUp: (_) => setState(() => _isTapped = false),
//         onTapCancel: () => setState(() => _isTapped = false),
//         onTap: () => widget.onChanged(!widget.value),
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 200),
//           padding: const EdgeInsets.all(16),
//           margin: const EdgeInsets.only(bottom: 8),
//           decoration: BoxDecoration(
//             color: _isTapped
//                 ? primaryColor.commonOpacity(0.05)
//                 : widget.showBackground
//                 ? Colors.grey.shade50
//                 : backgroundColor,
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(
//               color: Colors.grey.shade200,
//               width: 1,
//             ),
//             boxShadow: [
//               if (!_isTapped)
//                 BoxShadow(
//                   color: Colors.black.commonOpacity(0.03),
//                   blurRadius: 10,
//                   offset: const Offset(0, 4),
//                 ),
//             ],
//           ),
//           child: Row(
//             children: [
//               // Icon Container
//               if (widget.icon != null)
//                 Container(
//                   width: 44,
//                   height: 44,
//                   decoration: BoxDecoration(
//                     color: primaryColor.commonOpacity(0.1),
//                     shape: BoxShape.circle,
//                   ),
//                   child: Icon(
//                     widget.icon,
//                     color: widget.iconColor ?? primaryColor,
//                     size: 22,
//                   ),
//                 ),
//
//               if (widget.icon != null) const SizedBox(width: 16),
//
//               // Title and Subtitle
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       widget.title,
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.black87,
//                       ),
//                     ),
//                     if (widget.subtitle != null) ...[
//                       const SizedBox(height: 4),
//                       Text(
//                         widget.subtitle!,
//                         style: TextStyle(
//                           fontSize: 13,
//                           color: Colors.grey.shade600,
//                         ),
//                       ),
//                     ],
//                   ],
//                 ),
//               ),
//
//               const SizedBox(width: 12),
//
//               // Status Indicator
//               AnimatedContainer(
//                 duration: const Duration(milliseconds: 200),
//                 padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                 decoration: BoxDecoration(
//                   color: widget.value
//                       ? primaryColor.commonOpacity(0.1)
//                       : Colors.grey.shade200,
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: Text(
//                   widget.value ? 'ON' : 'OFF',
//                   style: TextStyle(
//                     fontSize: 12,
//                     fontWeight: FontWeight.w600,
//                     color: widget.value ? primaryColor : Colors.grey.shade600,
//                   ),
//                 ),
//               ),
//
//               const SizedBox(width: 12),
//
//               // Custom Switch
//               Transform.scale(
//                 scale: 0.9,
//                 child: Switch.adaptive(
//                   value: widget.value,
//                   onChanged: widget.onChanged,
//                   activeColor: primaryColor,
//                   inactiveTrackColor: Colors.grey.shade400,
//                   trackOutlineColor: MaterialStateProperty.resolveWith<Color?>(
//                         (Set<MaterialState> states) {
//                       return Colors.transparent;
//                     },
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//

// import 'package:di_cqur/core/widgets/headings.dart';
// import 'package:flutter/material.dart';
//
// class SwitchRowTile extends StatelessWidget {
//   final String title;
//   final bool value;
//   final ValueChanged<bool> onChanged;
//   final IconData? icon;
//
//   const SwitchRowTile({
//     super.key,
//     required this.title,
//     required this.value,
//     required this.onChanged,
//     this.icon,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//       margin: const EdgeInsets.symmetric(vertical: 4),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(10),
//         color: Colors.grey.shade100,
//       ),
//       child: Row(
//         children: [
//           if (icon != null) ...[
//             Icon(icon, size: 20, color: Colors.blue),
//             const SizedBox(width: 10),
//           ],
//           Expanded(
//             child:
//               headingWidget(heading: title)
//             // Text(
//             //   title,
//             //   style: const TextStyle(
//             //     fontSize: 15,
//             //     fontWeight: FontWeight.w500,
//             //   ),
//             // ),
//           ),
//           Switch(
//             value: value,
//             onChanged: onChanged,
//           ),
//         ],
//       ),
//     );
//   }
// }