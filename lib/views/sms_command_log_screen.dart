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
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.background, // Premium background
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: colors.onSurface, size: 22),
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.pop(context);
          },
        ),
        centerTitle: true,
        title: Text(
          'Command Logs',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
            letterSpacing: 0.5,
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          // IconButton(
          //   icon: Icon(Icons.delete_sweep_rounded, color: colors.error),
          //   tooltip: 'Clear All Logs',
          //   onPressed: () {
          //     HapticFeedback.heavyImpact();
          //     _showClearLogsDialog(context, colors);
          //   },
          // ),
          // const SizedBox(width: 8),
        ],
      ),
      body: BlocBuilder<CommandLogCubit, CommandLogState>(
        builder: (context, state) {
          if (state is CommandLogLoading) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 3));
          }

          if (state is CommandLogError) {
            return _buildErrorState(colors, state.message);
          }

          if (state is CommandLogLoaded) {
            final logs = state.logs;

            if (logs.isEmpty) {
              return _buildEmptyState(colors);
            }

            // Reverse once for chronological order performance optimization
            final reversedLogs = logs.reversed.toList();

            return ListView.separated(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              itemCount: reversedLogs.length,
              padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 40),
              separatorBuilder: (_, __) => const SizedBox(height: 12),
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

  // ---------------------------------------------------------------------------
  // UI Helpers
  // ---------------------------------------------------------------------------

  Widget _buildEmptyState(ColorScheme colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.blue.commonOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.blue.commonOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.terminal_rounded, size: 56, color: Colors.blue),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'No Command Logs Yet',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colors.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Executed commands and their delivery status will appear here in real-time.',
              style: TextStyle(fontSize: 15, color: colors.onSurfaceVariant, height: 1.5),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(ColorScheme colors, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.error.commonOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.error_outline_rounded, size: 48, color: colors.error),
            ),
            const SizedBox(height: 24),
            Text(
              'Failed to Load Logs',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: colors.onSurface),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, height: 1.5),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                context.read<CommandLogCubit>().loadLogs();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                elevation: 0,
              ),
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showClearLogsDialog(BuildContext context, ColorScheme colors) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.error.commonOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.warning_amber_rounded, color: colors.error, size: 24),
            ),
            const SizedBox(width: 12),
            Text('Clear Logs', style: TextStyle(color: colors.onSurface, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Are you sure you want to permanently delete all command logs? This action cannot be undone.',
          style: TextStyle(color: colors.onSurfaceVariant, height: 1.5),
        ),
        actionsPadding: const EdgeInsets.only(right: 16, bottom: 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Cancel', style: TextStyle(color: colors.onSurfaceVariant, fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            onPressed: () {
              context.read<CommandLogCubit>().clearLogs();
              Navigator.pop(dialogContext);
            },
            child: const Text('Clear All', style: TextStyle(fontWeight: FontWeight.bold)),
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
    final delayMs = (index % 10) * 50;
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 400 + delayMs),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 24 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PREMIUM LOG TILE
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
    HapticFeedback.selectionClick();
    setState(() {
      _expanded = !_expanded;
    });
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Text('$label copied to clipboard', style: const TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: Colors.grey.shade900,
      ),
    );
  }

  Color _getStatusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('success') || s.contains('sent') || s.contains('ok') || s.contains('delivered')) {
      return Colors.green;
    }
    if (s.contains('failed') || s.contains('error') || s.contains('fail')) {
      return Colors.red;
    }
    if (s.contains('skipped') || s.contains('pending')) {
      return Colors.orange;
    }
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final statusColor = _getStatusColor(widget.log.status);

    String formattedTime = widget.log.sentAt;
    try {
      final dt = DateTime.parse(widget.log.sentAt).toLocal();
      formattedTime = DateFormat('MMM dd, yyyy • hh:mm:ss a').format(dt);
    } catch (_) {}

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _expanded ? statusColor.commonOpacity(0.5) : colors.outlineVariant.commonOpacity(0.6),
          width: _expanded ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.commonOpacity(_expanded ? 0.08 : 0.04),
            blurRadius: _expanded ? 20 : 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _toggle,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Row
                  Row(
                    children: [
                      Expanded(
                        child: FutureBuilder<String?>(
                          future: _deviceNameFuture,
                          builder: (context, snapshot) {
                            final deviceName = snapshot.connectionState == ConnectionState.waiting
                                ? 'Loading...'
                                : (snapshot.data ?? widget.log.phoneNo);

                            return Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.commonOpacity(0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.cell_tower_rounded, size: 18, color: Colors.blue),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    deviceName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),

                      const SizedBox(width: 8),

                      // Status Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: statusColor.commonOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: statusColor.commonOpacity(0.3), width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 6),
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

                      const SizedBox(width: 12),

                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.fastOutSlowIn,
                        child: Icon(Icons.keyboard_arrow_down_rounded, color: colors.onSurfaceVariant.commonOpacity(0.6)),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Terminal Style Command Box
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black.commonOpacity(0.4) : const Color(0xFF0F172A), // Dark slate
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isDark ? Colors.white12 : Colors.transparent),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '>_',
                          style: TextStyle(
                            color: Color(0xFF34D399), // Emerald
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.log.command,
                            maxLines: _expanded ? null : 1,
                            overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                              color: Color(0xFFE2E8F0), // Slate 200
                              height: 1.4,
                            ),
                          ),
                        ),
                        if (_expanded) ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => _copyToClipboard(context, widget.log.command, 'Command'),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: Icon(Icons.copy_rounded, size: 18, color: Colors.grey.shade400),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Expanded Details Section
                  AnimatedCrossFade(
                    firstChild: const SizedBox(width: double.infinity),
                    secondChild: Padding(
                      padding: const EdgeInsets.only(top: 16.0),
                      child: Column(
                        children: [
                          Divider(height: 1, color: colors.outlineVariant.commonOpacity(0.4)),
                          const SizedBox(height: 16),

                          _DetailRow(
                            icon: Icons.info_outline_rounded,
                            label: 'Status',
                            value: widget.log.status,
                            valueColor: statusColor,
                            onCopy: () => _copyToClipboard(context, widget.log.status, 'Status'),
                          ),
                          const SizedBox(height: 12),
                          _DetailRow(
                            icon: Icons.sim_card_outlined,
                            label: 'Phone/SIM',
                            value: widget.log.phoneNo,
                            onCopy: () => _copyToClipboard(context, widget.log.phoneNo, 'Phone number'),
                          ),
                          const SizedBox(height: 12),
                          _DetailRow(
                            icon: Icons.access_time_rounded,
                            label: 'Sent At',
                            value: formattedTime,
                            onCopy: () => _copyToClipboard(context, formattedTime, 'Timestamp'),
                          ),
                        ],
                      ),
                    ),
                    crossFadeState: _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                    duration: const Duration(milliseconds: 250),
                  ),

                  // Collapsed Timestamp Footer
                  if (!_expanded) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.access_time_rounded, size: 14, color: colors.onSurfaceVariant.commonOpacity(0.8)),
                        const SizedBox(width: 6),
                        Text(
                          formattedTime,
                          style: TextStyle(
                            color: colors.onSurfaceVariant.commonOpacity(0.9),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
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
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(icon, size: 18, color: colors.onSurfaceVariant),
        const SizedBox(width: 12),
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: valueColor ?? colors.onSurface,
            ),
          ),
        ),
        InkWell(
          onTap: onCopy,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(6.0),
            child: Icon(Icons.copy_rounded, size: 16, color: colors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}