import 'package:flutter/material.dart';

class AppBarTitleWithSubtitle extends StatelessWidget {
  final String title;
  final String subtitle;
  final int subtitleMaxLines;

  const AppBarTitleWithSubtitle({
    super.key,
    required this.title,
    required this.subtitle,
    this.subtitleMaxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    // Access the current color scheme
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          // style: (Theme.of(context).textTheme.titleMedium)?.copyWith(
          //   fontWeight: FontWeight.w600,
          //  // color: colorScheme.onPrimary,
          // ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: subtitleMaxLines,
          overflow: TextOverflow.ellipsis,
          style: (Theme.of(
            context,
          ).textTheme.bodySmall)?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

// import 'package:flutter/material.dart';
//
// class AppBarTitleWithSubtitle extends StatelessWidget {
//   final String title;
//   final String subtitle;
//   final int subtitleMaxLines;
//
//   const AppBarTitleWithSubtitle({
//     super.key,
//     required this.title,
//     required this.subtitle,
//     this.subtitleMaxLines = 1,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           title,
//           style: Theme.of(context).textTheme.titleMedium?.copyWith(
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//         Text(
//           subtitle,
//           maxLines: subtitleMaxLines,
//           overflow: TextOverflow.ellipsis,
//           style: Theme.of(context).textTheme.bodySmall,
//         ),
//       ],
//     );
//   }
// }
