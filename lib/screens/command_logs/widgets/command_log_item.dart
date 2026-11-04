import 'package:intl/intl.dart';
import 'package:di_cqur/data/models/command_log_model.dart';
import 'package:di_cqur/core/utils/app_exports.dart';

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

  bool get _isIncoming {
    final s = widget.log.status.toLowerCase();
    return s.contains('received') || s.contains('incoming');
  }

  bool get _isFailed {
    final s = widget.log.status.toLowerCase();
    return s.contains('failed') || s.contains('error') || s.contains('fail');
  }

  String get _directionTitle {
    if (_isFailed) return 'Failed Command';
    if (_isIncoming) return 'Incoming';
    return 'Outgoing';
  }

  IconData get _directionIcon {
    if (_isFailed) return Icons.error_outline_rounded;
    if (_isIncoming) return Icons.south_west_rounded;
    return Icons.north_east_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final statusColor = _getStatusColor(widget.log.status);
    final iconData = _directionIcon;
    final directionLabel = _directionTitle;

    final shortTime = _formatShortDate(widget.log.sentAt);
    final fullTime = _formatFullDate(widget.log.sentAt);

    return CommonContainer(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _expanded
              ? statusColor.commonOpacity(0.35)
              : colors.outlineVariant.commonOpacity(0.28),
          width: 1.1,
        ),
        boxShadow: [
          if (_expanded)
            BoxShadow(
              color: statusColor.commonOpacity(0.08),
              blurRadius: 18,
              offset: const Offset(0, 4),
            )
          else
            BoxShadow(
              color: Colors.black.commonOpacity(isDark ? 0.2 : 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _toggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 14.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CommonContainer(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: statusColor.commonOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: statusColor.commonOpacity(0.24),
                          width: 1,
                        ),
                      ),
                      child: Icon(iconData, size: 20, color: statusColor),
                    ),
                    12.horizontalSpace,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            directionLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.1,
                              color: colors.onSurface,
                            ),
                          ),
                          3.verticalSpace,
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                size: 12,
                                color: colors.onSurfaceVariant.commonOpacity(
                                  0.7,
                                ),
                              ),
                              4.horizontalSpace,
                              Text(
                                shortTime,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: colors.onSurfaceVariant.commonOpacity(
                                    0.85,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    8.horizontalSpace,
                    CommonContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.commonOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: statusColor.commonOpacity(0.32),
                          width: 0.9,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CommonContainer(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          5.horizontalSpace,
                          Text(
                            widget.log.status.toUpperCase(),
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    6.horizontalSpace,
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.expand_more_rounded,
                        size: 20,
                        color: colors.onSurfaceVariant.commonOpacity(0.7),
                      ),
                    ),
                  ],
                ),

                12.verticalSpace,
                CommonContainer(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest.commonOpacity(0.35),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.outlineVariant.commonOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    widget.log.command,
                    maxLines: _expanded ? null : 2,
                    overflow: _expanded
                        ? TextOverflow.visible
                        : TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                      letterSpacing: 0.2,
                      height: 1.35,
                    ),
                  ),
                ),
                AnimatedCrossFade(
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 14.0),
                    child: Column(
                      children: [
                        Divider(
                          height: 1,
                          color: colors.outlineVariant.commonOpacity(0.2),
                        ),
                        12.verticalSpace,
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 13,
                              color: colors.onSurfaceVariant.commonOpacity(0.7),
                            ),
                            6.horizontalSpace,
                            Text(
                              fullTime,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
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

  const DetailRow({
    super.key,
    required this.label,
    required this.value,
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
            color: colors.onSurfaceVariant.commonOpacity(0.8),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'monospace',
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: valueColor ?? colors.onSurface,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}
