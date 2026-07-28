import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/db/db_model/command_log_model.dart';
import 'package:di_cqur/repository/site_repo.dart';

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
        centerTitle: false,
        title: const Text(
          'Command Logs',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: 'Clear All Logs',
            onPressed: () => _showClearLogsDialog(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocBuilder<CommandLogCubit, CommandLogState>(
        builder: (context, state) {
          if (state is CommandLogLoading) {
            return const Center(child: CircularProgressIndicator.adaptive());
          }

          if (state is CommandLogError) {
            return _buildErrorState(theme, state.message);
          }

          if (state is CommandLogLoaded) {
            final logs = state.logs;

            if (logs.isEmpty) {
              return _buildEmptyState(theme);
            }

            // Reverse once for chronological order performance optimization
            final reversedLogs = logs;

            return ListView.separated(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              itemCount: reversedLogs.length,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              separatorBuilder: (_, __) =>  12.verticalSpace,
              itemBuilder: (context, index) {
                // Wrapped in staggered scroll animation widget
                return _AnimatedLogItem(
                  index: index,
                  child: _LogTile(
                    key: ValueKey(reversedLogs[index].id),
                    log: reversedLogs[index],
                  ),
                );
              },
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withAlpha(20),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.terminal_rounded,
              size: 56,
              color: theme.colorScheme.primary,
            ),
          ),
          20.verticalSpace,
          Text(
            'No Command Logs Yet',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          6.verticalSpace,
          Text(
            'Executed commands will appear here in real-time.',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(ThemeData theme, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: theme.colorScheme.error,
              ),
            ),
           16.verticalSpace,
            Text(
              'Failed to Load Logs',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
             8.verticalSpace,
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.hintColor,
              ),
            ),
          20.verticalSpace,
            ElevatedButton.icon(
              onPressed: () => context.read<CommandLogCubit>().loadLogs(),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showClearLogsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange),
            SizedBox(width: 8),
            Text('Clear Logs'),
          ],
        ),
        content: const Text(
          'Are you sure you want to permanently delete all command logs?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () {
              context.read<CommandLogCubit>().clearLogs();
              Navigator.pop(dialogContext);
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// STAGGERED ITEM SCROLL ANIMATION WRAPPER
// ─────────────────────────────────────────────────────────────────────────────
class _AnimatedLogItem extends StatelessWidget {
  final int index;
  final Widget child;

  const _AnimatedLogItem({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    // Cap index delay so items far down the list animate swiftly when scrolled into view
    final delayMs = (index % 10) * 50;

    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 400 + delayMs),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 24 * (1 - value)), // Gentle slide-up
          child: Opacity(
            opacity: value, // Smooth fade-in
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LOG TILE
// ─────────────────────────────────────────────────────────────────────────────
class _LogTile extends StatefulWidget {
  final CommandLog log;

  const _LogTile({super.key, required this.log});

  @override
  State<_LogTile> createState() => _LogTileState();
}

class _LogTileState extends State<_LogTile> {
  bool _expanded = false;
  Future<String?>? _deviceNameFuture;

  @override
  void initState() {
    super.initState();
    _deviceNameFuture = SiteRepository.getDeviceNameByPhone(widget.log.phoneNo);
  }

  void _toggle() {
    setState(() {
      _expanded = !_expanded;
    });
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            8.horizontalSpace,
            Text('$label copied to clipboard'),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Color _getStatusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('success') || s.contains('sent') || s.contains('ok')) {
      return const Color(0xFF10B981);
    }
    if (s.contains('failed') || s.contains('error') || s.contains('fail')) {
      return const Color(0xFFEF4444);
    }
    if (s.contains('skipped') || s.contains('pending')) {
      return const Color(0xFFF59E0B);
    }
    return const Color(0xFF6B7280);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final statusColor = _getStatusColor(widget.log.status);

    String formattedTime = widget.log.sentAt;
    try {
      final dt = DateTime.parse(widget.log.sentAt).toLocal();
      formattedTime = DateFormat('MMM dd, yyyy • hh:mm:ss a').format(dt);
    } catch (_) {}

    return Material(
      color: Colors.transparent,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.fastOutSlowIn,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2128) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _expanded
                ? statusColor.withAlpha(120)
                : (isDark ? Colors.white12 : Colors.grey.shade200),
            width: _expanded ? 1.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: _expanded
                  ? statusColor.withAlpha(20)
                  : Colors.black.withAlpha(isDark ? 30 : 8),
              blurRadius: _expanded ? 12 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: InkWell(
          onTap: _toggle,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FutureBuilder<String?>(
                        future: _deviceNameFuture,
                        builder: (context, snapshot) {
                          final deviceName =
                              snapshot.connectionState ==
                                  ConnectionState.waiting
                              ? 'Loading site...'
                              : (snapshot.data ?? widget.log.phoneNo);

                          return Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withAlpha(
                                    20,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.cell_tower_rounded,
                                  size: 16,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                               10.horizontalSpace,
                              Expanded(
                                child: Text(
                                  deviceName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),

                    8.horizontalSpace,

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withAlpha(22),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: statusColor.withAlpha(60),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          6.horizontalSpace,
                          Text(
                            widget.log.status.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),

             8.horizontalSpace,

                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.fastOutSlowIn,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: theme.hintColor,
                      ),
                    ),
                  ],
                ),

               12.verticalSpace,

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withAlpha(100)
                        : const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text(
                        '>_',
                        style: TextStyle(
                          color: Color(0xFF34D399),
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          fontSize: 13,
                        ),
                      ),
                      8.horizontalSpace,
                      Expanded(
                        child: Text(
                          widget.log.command,
                          maxLines: _expanded ? null : 1,
                          overflow: _expanded
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: Color(0xFFE2E8F0),
                            height: 1.4,
                          ),
                        ),
                      ),
                      if (_expanded) ...[
                         8.horizontalSpace,
                        InkWell(
                          onTap: () => _copyToClipboard(
                            context,
                            widget.log.command,
                            'Command',
                          ),
                          borderRadius: BorderRadius.circular(6),
                          child: const Padding(
                            padding: EdgeInsets.all(4.0),
                            child: Icon(
                              Icons.copy_rounded,
                              size: 16,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                AnimatedCrossFade(
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 16.0),
                    child: Column(
                      children: [
                        const Divider(height: 1, thickness: 0.6),
                         14.verticalSpace,

                        _DetailRow(
                          icon: Icons.info_outline_rounded,
                          label: 'Status',
                          value: widget.log.status,
                          valueColor: statusColor,
                          onCopy: () => _copyToClipboard(
                            context,
                            widget.log.status,
                            'Status',
                          ),
                        ),

                         10.verticalSpace,

                        _DetailRow(
                          icon: Icons.sim_card_outlined,
                          label: 'Phone / SIM',
                          value: widget.log.phoneNo,
                          onCopy: () => _copyToClipboard(
                            context,
                            widget.log.phoneNo,
                            'Phone number',
                          ),
                        ),

                         10.verticalSpace,

                        _DetailRow(
                          icon: Icons.access_time_rounded,
                          label: 'Sent At',
                          value: formattedTime,
                          onCopy: () => _copyToClipboard(
                            context,
                            formattedTime,
                            'Timestamp',
                          ),
                        ),
                      ],
                    ),
                  ),
                  crossFadeState: _expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 250),
                ),

                if (!_expanded) ...[
                   10.verticalSpace,
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 13,
                        color: theme.hintColor.withAlpha(180),
                      ),
                       6.horizontalSpace,
                      Text(
                        formattedTime,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.hintColor.withAlpha(180),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DETAIL ROW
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
      children: [
        Icon(icon, size: 16, color: theme.hintColor),
        10.horizontalSpace,
        SizedBox(
          width: 85,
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
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w500,
              color: valueColor ?? theme.textTheme.bodyMedium?.color,
            ),
          ),
        ),
        InkWell(
          onTap: onCopy,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: Icon(Icons.copy_rounded, size: 14, color: theme.hintColor),
          ),
        ),
      ],
    );
  }
}
