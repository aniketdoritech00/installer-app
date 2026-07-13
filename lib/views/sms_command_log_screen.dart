import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:di_cqur/cubits/command_log/command_log_cubit.dart';
import '../../db/db_model/command_log_model.dart';
import '../repository/site_repo.dart';

class CommandLogScreen extends StatefulWidget {
  const CommandLogScreen({super.key});

  @override
  State<CommandLogScreen> createState() => _CommandLogScreenState();
}

class _CommandLogScreenState extends State<CommandLogScreen> {
  @override
  void initState() {
    super.initState();
    context.read<CommandLogCubit>().loadLogs();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Command Logs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Clear All Logs',
            onPressed: () => _showClearLogsDialog(context),
          ),
        ],
      ),
      body: BlocBuilder<CommandLogCubit, CommandLogState>(
        builder: (context, state) {
          if (state is CommandLogLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is CommandLogError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline,
                        size: 48, color: theme.colorScheme.error),
                    const SizedBox(height: 16),
                    Text(
                      'Failed to load logs',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(state.message, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () =>
                          context.read<CommandLogCubit>().loadLogs(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is CommandLogLoaded) {
            final logs = state.logs;

            if (logs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.terminal_rounded,
                        size: 64, color: theme.disabledColor),
                    const SizedBox(height: 16),
                    Text(
                      'No logs found',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(color: theme.disabledColor),
                    ),
                  ],
                ),
              );
            }

            return ListView.separated(
              itemCount: logs.length,
              padding: const EdgeInsets.all(16),
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final log = logs.reversed.toList()[index];
                return _LogTile(log: log);
              },
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  void _showClearLogsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Logs'),
        content: const Text(
          'Are you sure you want to permanently delete all command logs?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<CommandLogCubit>().clearLogs();
              Navigator.pop(dialogContext);
            },
            child: Text(
              'Clear All',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LOG TILE — tap to expand, shows full status + command + copy buttons
// ─────────────────────────────────────────────────────────────────────────────
class _LogTile extends StatefulWidget {
  final CommandLog log;
  const _LogTile({required this.log});

  @override
  State<_LogTile> createState() => _LogTileState();
}

class _LogTileState extends State<_LogTile>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late final AnimationController _controller;
  late final Animation<double> _expandAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _expandAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    _expanded ? _controller.forward() : _controller.reverse();
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied to clipboard'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Color _getStatusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('success') || s.contains('sent')) return Colors.green;
    if (s.contains('failed') || s.contains('error')) return Colors.red;
    if (s.contains('skipped') || s.contains('pending')) return Colors.orange;
    return Colors.blueGrey;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final statusColor = _getStatusColor(widget.log.status);

    String formattedTime = widget.log.sentAt;
    try {
      final dt = DateTime.parse(widget.log.sentAt).toLocal();
      formattedTime = DateFormat('dd-MM-yyyy • HH:mm:ss').format(dt);
    } catch (_) {}

    // Truncated badge label for collapsed state
    final String statusLabel = widget.log.status.length > 12
        ? '${widget.log.status.substring(0, 12).toUpperCase()}…'
        : widget.log.status.toUpperCase();

    return GestureDetector(
      onTap: _toggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _expanded
                ? statusColor.withOpacity(0.45)
                : (isDark ? Colors.white10 : Colors.grey.shade200),
            width: _expanded ? 1.5 : 1.0,
          ),
        ),
        child: Padding(
          key: ValueKey(widget.log.id),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header row: site chip + status badge + chevron ──────
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Site name chip
                  Expanded(
                    child: FutureBuilder<String?>(
                      future: SiteRepository.getDeviceNameByPhone(
                          widget.log.phoneNo),
                      builder: (context, snapshot) {
                        final deviceName =
                        snapshot.connectionState == ConnectionState.waiting
                            ? 'Loading…'
                            : snapshot.hasError
                            ? 'Error'
                            : (snapshot.data ?? widget.log.phoneNo);

                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withAlpha(25),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Site: $deviceName',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Status badge — truncated when collapsed, full when expanded
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: _expanded ? 200 : 120,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: statusColor.withOpacity(0.31),
                          width: 1.0,
                        ),
                      ),
                      child: Text(
                        _expanded
                            ? widget.log.status.toUpperCase()
                            : statusLabel,
                        overflow: _expanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                        maxLines: _expanded ? null : 1,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 6),

                  // Animated chevron
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: theme.hintColor,
                    ),
                  ),
                ],
              ),

              const Divider(height: 24, thickness: 0.5),

              // ── Command preview (1 line collapsed / full expanded) ──
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.keyboard_command_key,
                      size: 15, color: theme.hintColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.log.command,
                      maxLines: _expanded ? null : 1,
                      overflow: _expanded
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      softWrap: true,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  // Copy command button — only when expanded
                  if (_expanded) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () =>
                          _copyToClipboard(context, widget.log.command),
                      child: Icon(Icons.copy_rounded,
                          size: 15, color: theme.hintColor),
                    ),
                  ],
                ],
              ),

              // ── Expanded detail panel ───────────────────────────────
              SizeTransition(
                sizeFactor: _expandAnim,
                axisAlignment: -1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    const Divider(height: 1, thickness: 0.5),
                    const SizedBox(height: 16),

                    // Full status
                    _DetailRow(
                      icon: Icons.info_outline_rounded,
                      label: 'Status',
                      value: widget.log.status,
                      valueColor: statusColor,
                      onCopy: () =>
                          _copyToClipboard(context, widget.log.status),
                    ),

                    const SizedBox(height: 12),

                    // Full command
                    _DetailRow(
                      icon: Icons.terminal_rounded,
                      label: 'Command',
                      value: widget.log.command,
                      onCopy: () =>
                          _copyToClipboard(context, widget.log.command),
                    ),

                    const SizedBox(height: 12),

                    // SIM / Phone
                    _DetailRow(
                      icon: Icons.sim_card_outlined,
                      label: 'SIM / Phone',
                      value: widget.log.phoneNo,
                      onCopy: () =>
                          _copyToClipboard(context, widget.log.phoneNo),
                    ),

                    const SizedBox(height: 12),

                    // Timestamp
                    _DetailRow(
                      icon: Icons.access_time_rounded,
                      label: 'Sent At',
                      value: formattedTime,
                      onCopy: () =>
                          _copyToClipboard(context, formattedTime),
                    ),

                    const SizedBox(height: 4),
                  ],
                ),
              ),

              // ── Timestamp footer (collapsed only) ───────────────────
              if (!_expanded) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.access_time,
                        size: 14, color: theme.hintColor),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        formattedTime,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.hintColor),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DETAIL ROW — icon + label + full-wrap value + copy button
// ─────────────────────────────────────────────────────────────────────────────
class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final VoidCallback onCopy;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onCopy,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: theme.hintColor),
        const SizedBox(width: 8),
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.hintColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            softWrap: true,
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              color: valueColor,
            ),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: onCopy,
          child: Icon(Icons.copy_rounded, size: 14, color: theme.hintColor),
        ),
      ],
    );
  }
}


// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:intl/intl.dart';
// import 'package:di_cqur/cubits/command_log/command_log_cubit.dart';
// import '../../db/db_model/command_log_model.dart';
// import '../repository/site_repo.dart';
//
// class CommandLogScreen extends StatefulWidget {
//   const CommandLogScreen({super.key});
//
//   @override
//   State<CommandLogScreen> createState() => _CommandLogScreenState();
// }
//
// class _CommandLogScreenState extends State<CommandLogScreen> {
//   @override
//   void initState() {
//     super.initState();
//     context.read<CommandLogCubit>().loadLogs();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Command Logs'),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.delete_sweep_outlined),
//             tooltip: 'Clear All Logs',
//             onPressed: () => _showClearLogsDialog(context),
//           ),
//         ],
//       ),
//       body: BlocBuilder<CommandLogCubit, CommandLogState>(
//         builder: (context, state) {
//           if (state is CommandLogLoading) {
//             return const Center(child: CircularProgressIndicator());
//           }
//
//           if (state is CommandLogError) {
//             return Center(
//               child: Padding(
//                 padding: const EdgeInsets.all(24.0),
//                 child: Column(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Icon(Icons.error_outline,
//                         size: 48, color: theme.colorScheme.error),
//                     const SizedBox(height: 16),
//                     Text(
//                       'Failed to load logs',
//                       style: theme.textTheme.titleMedium
//                           ?.copyWith(fontWeight: FontWeight.bold),
//                     ),
//                     const SizedBox(height: 8),
//                     Text(state.message, textAlign: TextAlign.center),
//                     const SizedBox(height: 16),
//                     ElevatedButton.icon(
//                       onPressed: () =>
//                           context.read<CommandLogCubit>().loadLogs(),
//                       icon: const Icon(Icons.refresh),
//                       label: const Text('Retry'),
//                     ),
//                   ],
//                 ),
//               ),
//             );
//           }
//
//           if (state is CommandLogLoaded) {
//             final logs = state.logs;
//
//             if (logs.isEmpty) {
//               return Center(
//                 child: Column(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Icon(Icons.terminal_rounded,
//                         size: 64, color: theme.disabledColor),
//                     const SizedBox(height: 16),
//                     Text(
//                       'No logs found',
//                       style: theme.textTheme.titleMedium
//                           ?.copyWith(color: theme.disabledColor),
//                     ),
//                   ],
//                 ),
//               );
//             }
//
//             return ListView.separated(
//               itemCount: logs.length,
//               padding: const EdgeInsets.all(16),
//               separatorBuilder: (_, __) => const SizedBox(height: 12),
//               itemBuilder: (context, index) {
//                 final log = logs.reversed.toList()[index];
//                 return _LogTile(log: log);
//               },
//             );
//           }
//
//           return const SizedBox.shrink();
//         },
//       ),
//     );
//   }
//
//   void _showClearLogsDialog(BuildContext context) {
//     showDialog(
//       context: context,
//       builder: (dialogContext) => AlertDialog(
//         title: const Text('Clear Logs'),
//         content: const Text(
//           'Are you sure you want to permanently delete all command logs?',
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(dialogContext),
//             child: const Text('Cancel'),
//           ),
//           TextButton(
//             onPressed: () {
//               context.read<CommandLogCubit>().clearLogs();
//               Navigator.pop(dialogContext);
//             },
//             child: Text(
//               'Clear All',
//               style:
//               TextStyle(color: Theme.of(context).colorScheme.error),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _LogTile extends StatelessWidget {
//   final CommandLog log;
//
//   const _LogTile({required this.log});
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final isDark = theme.brightness == Brightness.dark;
//
//     String formattedTime = log.sentAt;
//     try {
//       final dateTime = DateTime.parse(log.sentAt).toLocal();
//       formattedTime = DateFormat('dd-MM-yyyy • HH:mm:ss').format(dateTime);
//     } catch (_) {}
//
//     final statusColor = _getStatusColor(log.status);
//
//     // Truncate long status strings for the badge (e.g. "SKIPPED: no permission")
//     final String statusLabel = log.status.length > 12
//         ? '${log.status.substring(0, 12).toUpperCase()}…'
//         : log.status.toUpperCase();
//
//     return Card(
//       elevation: 0,
//       margin: EdgeInsets.zero,
//       color: isDark ? const Color(0xFF1E1E1E) : Colors.grey.shade50,
//       shape: RoundedRectangleBorder(
//         side: BorderSide(
//             color: isDark ? Colors.white10 : Colors.grey.shade200),
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Padding(
//         key: ValueKey(log.id),
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // ── Row 1: Site name + Status badge ────────────────────
//             Row(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Site name — takes all remaining space, truncates safely
//                 Expanded(
//                   child: FutureBuilder<String?>(
//                     future:
//                     SiteRepository.getDeviceNameByPhone(log.phoneNo),
//                     builder: (context, snapshot) {
//                       final deviceName =
//                       snapshot.connectionState == ConnectionState.waiting
//                           ? 'Loading…'
//                           : snapshot.hasError
//                           ? 'Error'
//                           : (snapshot.data ?? log.phoneNo);
//
//                       return Container(
//                         padding: const EdgeInsets.symmetric(
//                             horizontal: 10, vertical: 6),
//                         decoration: BoxDecoration(
//                           color:
//                           theme.colorScheme.primary.withAlpha(25),
//                           borderRadius: BorderRadius.circular(6),
//                         ),
//                         child: Text(
//                           'Site: $deviceName',
//                           overflow: TextOverflow.ellipsis,
//                           maxLines: 1,
//                           style: TextStyle(
//                             fontFamily: 'monospace',
//                             fontWeight: FontWeight.bold,
//                             color: theme.colorScheme.primary,
//                           ),
//                         ),
//                       );
//                     },
//                   ),
//                 ),
//
//                 const SizedBox(width: 8),
//
//                 // Status badge — fixed max-width so it never pushes site name
//                 ConstrainedBox(
//                   constraints: const BoxConstraints(maxWidth: 120),
//                   child: Tooltip(
//                     // Show full status on long-press
//                     message: log.status.toUpperCase(),
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 10, vertical: 4),
//                       decoration: BoxDecoration(
//                         color: statusColor.withOpacity(0.12),
//                         borderRadius: BorderRadius.circular(20),
//                         border: Border.all(
//                           color: statusColor.withOpacity(0.31),
//                           width: 1.0,
//                         ),
//                       ),
//                       child: Text(
//                         statusLabel,
//                         overflow: TextOverflow.ellipsis,
//                         maxLines: 1,
//                         textAlign: TextAlign.center,
//                         style: TextStyle(
//                           fontSize: 11,
//                           fontWeight: FontWeight.bold,
//                           color: statusColor,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//
//             const Divider(height: 24, thickness: 0.5),
//
//             // ── Row 2: Command (full wrap, no truncation) ───────────
//             Row(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Icon(Icons.phone_android,
//                     size: 16, color: theme.hintColor),
//                 const SizedBox(width: 8),
//                 const Text('Command:'),
//                 const SizedBox(width: 8),
//                 Icon(Icons.keyboard_command_key,
//                     size: 16, color: theme.hintColor),
//                 const SizedBox(width: 4),
//                 // Expanded so it wraps instead of overflowing
//                 Expanded(
//                   child: Text(
//                     log.command,
//                     softWrap: true,
//                     style: theme.textTheme.bodySmall?.copyWith(
//                       fontFamily: 'monospace',
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//
//             const SizedBox(height: 8),
//
//             // ── Row 3: Timestamp ────────────────────────────────────
//             Row(
//               children: [
//                 Icon(Icons.access_time,
//                     size: 16, color: theme.hintColor),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     formattedTime,
//                     overflow: TextOverflow.ellipsis,
//                     style: theme.textTheme.bodySmall
//                         ?.copyWith(color: theme.hintColor),
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Color _getStatusColor(String status) {
//     final s = status.toLowerCase();
//     if (s.contains('success') || s.contains('sent')) return Colors.green;
//     if (s.contains('failed') || s.contains('error')) return Colors.red;
//     if (s.contains('skipped')) return Colors.orange;
//     if (s.contains('pending')) return Colors.orange;
//     return Colors.blueGrey;
//   }
// }
//
// // import 'package:flutter/material.dart';
// // import 'package:flutter_bloc/flutter_bloc.dart';
// // import 'package:intl/intl.dart';
// // import 'package:flutter/material.dart';
// // import 'package:di_cqur/cubits/command_log/command_log_cubit.dart';
// // import '../../db/db_model/command_log_model.dart';
// // import '../repository/site_repo.dart';
// //
// // class CommandLogScreen extends StatefulWidget {
// //   const CommandLogScreen({super.key});
// //
// //   @override
// //   State<CommandLogScreen> createState() => _CommandLogScreenState();
// // }
// //
// // class _CommandLogScreenState extends State<CommandLogScreen> {
// //   @override
// //   void initState() {
// //     super.initState();
// //     // Fetch logs automatically when the screen mounts
// //     context.read<CommandLogCubit>().loadLogs();
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     final theme = Theme.of(context);
// //
// //     return Scaffold(
// //       appBar: AppBar(
// //         title: const Text('Command Logs'),
// //         actions: [
// //           IconButton(
// //             icon: const Icon(Icons.delete_sweep_outlined),
// //             tooltip: 'Clear All Logs',
// //             onPressed: () => _showClearLogsDialog(context),
// //           ),
// //         ],
// //       ),
// //       body: BlocBuilder<CommandLogCubit, CommandLogState>(
// //         builder: (context, state) {
// //           if (state is CommandLogLoading) {
// //             return const Center(child: CircularProgressIndicator());
// //           }
// //
// //           if (state is CommandLogError) {
// //             return Center(
// //               child: Padding(
// //                 padding: const EdgeInsets.all(24.0),
// //                 child: Column(
// //                   mainAxisAlignment: MainAxisAlignment.center,
// //                   children: [
// //                     Icon(
// //                       Icons.error_outline,
// //                       size: 48,
// //                       color: theme.colorScheme.error,
// //                     ),
// //                     const SizedBox(height: 16),
// //                     Text(
// //                       'Failed to load logs',
// //                       style: theme.textTheme.titleMedium?.copyWith(
// //                         fontWeight: FontWeight.bold,
// //                       ),
// //                     ),
// //                     const SizedBox(height: 8),
// //                     Text(state.message, textAlign: TextAlign.center),
// //                     const SizedBox(height: 16),
// //                     ElevatedButton.icon(
// //                       onPressed: () =>
// //                           context.read<CommandLogCubit>().loadLogs(),
// //                       icon: const Icon(Icons.refresh),
// //                       label: const Text('Retry'),
// //                     ),
// //                   ],
// //                 ),
// //               ),
// //             );
// //           }
// //
// //           if (state is CommandLogLoaded) {
// //             final logs = state.logs;
// //
// //             if (logs.isEmpty) {
// //               return Center(
// //                 child: Column(
// //                   mainAxisAlignment: MainAxisAlignment.center,
// //                   children: [
// //                     Icon(
// //                       Icons.terminal_rounded,
// //                       size: 64,
// //                       color: theme.disabledColor,
// //                     ),
// //                     const SizedBox(height: 16),
// //                     Text(
// //                       'No logs found',
// //                       style: theme.textTheme.titleMedium?.copyWith(
// //                         color: theme.disabledColor,
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               );
// //             }
// //
// //             return ListView.separated(
// //               itemCount: logs.length,
// //               padding: const EdgeInsets.all(16),
// //               separatorBuilder: (context, index) => const SizedBox(height: 12),
// //               itemBuilder: (context, index) {
// //                 // Showing newest logs first
// //                 final log = logs.reversed.toList()[index];
// //                 return _LogTile(log: log);
// //               },
// //             );
// //           }
// //
// //           return const SizedBox.shrink();
// //         },
// //       ),
// //     );
// //   }
// //
// //   void _showClearLogsDialog(BuildContext context) {
// //     showDialog(
// //       context: context,
// //       builder: (dialogContext) => AlertDialog(
// //         title: const Text('Clear Logs'),
// //         content: const Text(
// //           'Are you sure you want to permanently delete all command logs?',
// //         ),
// //         actions: [
// //           TextButton(
// //             onPressed: () => Navigator.pop(dialogContext),
// //             child: const Text('Cancel'),
// //           ),
// //           TextButton(
// //             onPressed: () {
// //               context.read<CommandLogCubit>().clearLogs();
// //               Navigator.pop(dialogContext);
// //             },
// //             child: Text(
// //               'Clear All',
// //               style: TextStyle(color: Theme.of(context).colorScheme.error),
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }
// //
// // class _LogTile extends StatelessWidget {
// //   final CommandLog log;
// //
// //   const _LogTile({required this.log});
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     final theme = Theme.of(context);
// //     final isDark = theme.brightness == Brightness.dark;
// //
// //     // Format the ISO timestamp to something readable
// //     String formattedTime = log.sentAt;
// //     try {
// //       final dateTime = DateTime.parse(log.sentAt).toLocal();
// //       formattedTime = DateFormat('dd-MM-yyyy • HH:mm:ss').format(dateTime);
// //     } catch (_) {}
// //
// //     final statusColor = _getStatusColor(log.status);
// //     return Card(
// //       elevation: 0,
// //       margin: EdgeInsets.zero,
// //       color: isDark ? const Color(0xFF1E1E1E) : Colors.grey.shade50,
// //       shape: RoundedRectangleBorder(
// //         side: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200),
// //         borderRadius: BorderRadius.circular(12),
// //       ),
// //       child: Padding(
// //         padding: const EdgeInsets.all(16.0),
// //         key: ValueKey(log.id),
// //         child: Column(
// //           crossAxisAlignment: CrossAxisAlignment.start,
// //           children: [
// //             Row(
// //               mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //               children: [
// //                 // Displaying Command Tag
// //                 FutureBuilder<String?>(
// //                   future: SiteRepository.getDeviceNameByPhone(log.phoneNo),
// //                   builder: (context, snapshot) {
// //                     if (snapshot.connectionState == ConnectionState.waiting) {
// //                       return const Text(
// //                         "Device: Loading...",
// //                         style: TextStyle(fontSize: 12, color: Colors.grey),
// //                       );
// //                     }
// //
// //                     if (snapshot.hasError) {
// //                       return const Text(
// //                         "Device: Error",
// //                         style: TextStyle(fontSize: 12, color: Colors.red),
// //                       );
// //                     }
// //
// //                     final deviceName = snapshot.data;
// //                     return Container(
// //                       padding: const EdgeInsets.symmetric(
// //                         horizontal: 10,
// //                         vertical: 6,
// //                       ),
// //                       decoration: BoxDecoration(
// //                         color: theme.colorScheme.primary.withAlpha(25),
// //                         borderRadius: BorderRadius.circular(6),
// //                       ),
// //                       child: Text(
// //                         "Site: ${deviceName ?? log.phoneNo}", //log.command,
// //                         style: TextStyle(
// //                           fontFamily: 'monospace',
// //                           fontWeight: FontWeight.bold,
// //                           color: theme.colorScheme.primary,
// //                         ),
// //                       ),
// //                     );
// //                   },
// //                 ),
// //
// //                 // Status Badge
// //                 Container(
// //                   padding: const EdgeInsets.symmetric(
// //                     horizontal: 10,
// //                     vertical: 4,
// //                   ),
// //                   decoration: BoxDecoration(
// //                     // 0.12 is roughly equivalent to 30/255 (about 12% opacity)
// //                     color: statusColor.withOpacity(0.12),
// //                     borderRadius: BorderRadius.circular(20),
// //                     // 0.31 is roughly equivalent to 80/255 (about 31% opacity)
// //                     border: Border.all(
// //                       color: statusColor.withValues(alpha: 0.31),
// //                       width: 1.0,
// //                     ),
// //                   ),
// //                   child: Text(
// //                     log.status.toUpperCase(),
// //                     overflow: TextOverflow.ellipsis,
// //                     style: TextStyle(
// //                       fontSize: 11,
// //                       fontWeight: FontWeight.bold,
// //                       color: statusColor,
// //                     ),
// //                   ),
// //                 ),
// //               ],
// //             ),
// //             const Divider(height: 24, thickness: 0.5),
// //             Row(
// //               crossAxisAlignment: CrossAxisAlignment.start,
// //               children: [
// //                 Expanded(
// //                   flex: 2,
// //                   child: Row(
// //                     children: [
// //                       Icon(Icons.phone_android, size: 16, color: theme.hintColor),
// //                       const SizedBox(width: 8),
// //                       Text("Command Tag:"),
// //                     ],
// //                   ),
// //                 ),
// //                 Expanded(
// //                   flex: 3,
// //                   child: Row(
// //                     crossAxisAlignment: CrossAxisAlignment.start,
// //                     children: [
// //                       Icon(Icons.keyboard_command_key, size: 16),
// //                       const SizedBox(width: 4),
// //                       Expanded(
// //                         child: Text(
// //                           '${log.command}',
// //                           softWrap: true,
// //                         ),
// //                       ),
// //                     ],
// //                   ),
// //                 ),
// //               ],
// //             ),
// //             // Row(
// //             //   children: [
// //             //     Icon(Icons.phone_android, size: 16, color: theme.hintColor),
// //             //     const SizedBox(width: 8),
// //             //     Text(
// //             //       "Command Tag:", //log.phoneNo,
// //             //
// //             //       style: theme.textTheme.bodyMedium?.copyWith(
// //             //         fontWeight: FontWeight.w500,
// //             //       ),
// //             //     ),
// //             //     // if (log.userId != null) ...[
// //             //    // const Spacer(),
// //             //     Icon(
// //             //       Icons.keyboard_command_key,
// //             //       size: 16,
// //             //       color: theme.hintColor,
// //             //     ),
// //             //     const SizedBox(width: 4),
// //             //     Text(
// //             //       '${log.command}',
// //             //       overflow: TextOverflow.ellipsis,
// //             //       softWrap: true,
// //             //       style: theme.textTheme.bodySmall,
// //             //     ),
// //             //     //  ],
// //             //   ],
// //             // ),
// //             const SizedBox(height: 8),
// //             Row(
// //               children: [
// //                 Icon(Icons.access_time, size: 16, color: theme.hintColor),
// //                 const SizedBox(width: 8),
// //                 Text(
// //                   formattedTime,
// //                   style: theme.textTheme.bodySmall?.copyWith(
// //                     color: theme.hintColor,
// //                   ),
// //                 ),
// //               ],
// //             ),
// //           ],
// //         ),
// //       ),
// //     );
// //   }
// //
// //   Color _getStatusColor(String status) {
// //     switch (status.toLowerCase()) {
// //       case 'sent':
// //       case 'success':
// //         return Colors.green;
// //       case 'pending':
// //         return Colors.orange;
// //       case 'failed':
// //       case 'error':
// //         return Colors.red;
// //       default:
// //         return Colors.blueGrey;
// //     }
// //   }
// // }
