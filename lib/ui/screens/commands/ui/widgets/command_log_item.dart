import 'package:intl/intl.dart';
import 'package:di_cqur/db/db_model/command_log_model.dart';
import 'package:di_cqur/utils/app_exports.dart';

class CommandLogItem extends StatelessWidget {
  final int index;
  final CommandLog log;
  final String? deviceName;

  const CommandLogItem({
    super.key,
    required this.log,
    required this.index,
    this.deviceName,
  });

  @override
  Widget build(BuildContext context) {
    final delayMs = (index % 10) * 35;
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 300 + delayMs),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 16 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: LogTile(
        key: ValueKey(log.id),
        log: log,
        resolvedDeviceName: deviceName,
      ),
    );
  }
}

class LogTile extends StatefulWidget {
  final CommandLog log;
  final String? resolvedDeviceName;

  const LogTile({super.key, required this.log, this.resolvedDeviceName});

  @override
  State<LogTile> createState() => _LogTileState();
}

class _LogTileState extends State<LogTile> {
  bool _expanded = false;

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() => _expanded = !_expanded);
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: text));
    context.showSuccess('$label copied to clipboard');
  }

  Color _getStatusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('success') ||
        s.contains('sent') ||
        s.contains('ok') ||
        s.contains('delivered')) {
      return const Color(0xFF10B981);
    }
    if (s.contains('received') || s.contains('incoming')) {
      return const Color(0xFF3B82F6);
    }
    if (s.contains('failed') || s.contains('error') || s.contains('fail')) {
      return const Color(0xFFEF4444);
    }
    if (s.contains('skipped') || s.contains('pending')) {
      return const Color(0xFFF59E0B);
    }
    return Colors.grey;
  }

  IconData _getStatusIcon(String status) {
    final s = status.toLowerCase();
    if (s.contains('received') || s.contains('incoming')) {
      return Icons.arrow_downward_rounded;
    }
    if (s.contains('failed') || s.contains('error')) {
      return Icons.error_outline_rounded;
    }
    if (s.contains('pending') || s.contains('skipped')) {
      return Icons.schedule_rounded;
    }
    return Icons.arrow_upward_rounded;
  }

  String _formatFullDate(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm:ss a').format(dt);
    } catch (_) {
      return raw;
    }
  }

  String _formatShortDate(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final dateToCheck = DateTime(dt.year, dt.month, dt.day);

      final timeStr = DateFormat('hh:mm a').format(dt);

      if (dateToCheck == today) {
        return 'Today, $timeStr';
      } else if (dateToCheck == yesterday) {
        return 'Yesterday, $timeStr';
      } else {
        return DateFormat('dd MMM, hh:mm a').format(dt);
      }
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColor = _getStatusColor(widget.log.status);
    final statusIcon = _getStatusIcon(widget.log.status);

    final shortTime = _formatShortDate(widget.log.sentAt);
    final fullTime = _formatFullDate(widget.log.sentAt);

    final displayName = widget.resolvedDeviceName ?? widget.log.phoneNo;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant.commonOpacity(0.4),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _toggle,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Row
                Row(
                  children: [
                    // Status Badge Icon
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: statusColor.commonOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(statusIcon, size: 16, color: statusColor),
                    ),
                    const SizedBox(width: 12),

                    // Device Name & Phone Number
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colors.onSurface,
                            ),
                          ),
                          Text(
                            widget.log.phoneNo,
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Time and Dropdown Toggle
                    Text(
                      shortTime,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.expand_more_rounded,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Clean Minimal Code Box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest.commonOpacity(0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.log.command,
                          maxLines: _expanded ? null : 1,
                          overflow: _expanded
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      if (_expanded) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _copyToClipboard(
                            context,
                            widget.log.command,
                            'Command',
                          ),
                          child: Icon(
                            Icons.copy_rounded,
                            size: 16,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Expanded Metadata Section
                AnimatedCrossFade(
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 14.0),
                    child: Column(
                      children: [
                        Divider(
                          height: 1,
                          color: colors.outlineVariant.commonOpacity(0.3),
                        ),
                        const SizedBox(height: 12),
                        DetailRow(
                          label: 'Status',
                          value: widget.log.status.toUpperCase(),
                          valueColor: statusColor,
                          onCopy: () => _copyToClipboard(
                            context,
                            widget.log.status,
                            'Status',
                          ),
                        ),

                        if (widget.log.userId != null) ...[
                          const SizedBox(height: 8),
                          DetailRow(
                            label: 'User ID',
                            value: widget.log.userId.toString(),
                            onCopy: () => _copyToClipboard(
                              context,
                              widget.log.userId.toString(),
                              'User ID',
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        DetailRow(
                          label: 'Sent At',
                          value: fullTime,
                          onCopy: () =>
                              _copyToClipboard(context, fullTime, 'Timestamp'),
                        ),
                      ],
                    ),
                  ),
                  crossFadeState: _expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 200),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final VoidCallback onCopy;

  const DetailRow({
    super.key,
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
        Text(
          label,
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'monospace',
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: valueColor ?? colors.onSurface,
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onCopy,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.all(2.0),
            child: Icon(
              Icons.copy_rounded,
              size: 14,
              color: colors.onSurfaceVariant.commonOpacity(0.7),
            ),
          ),
        ),
      ],
    );
  }
}
