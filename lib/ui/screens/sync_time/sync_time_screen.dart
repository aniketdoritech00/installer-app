import 'dart:async';

import 'package:di_cqur/shared_preference/app_preferences.dart';
import 'package:di_cqur/utils/app_confirmation_popup.dart';
import 'package:di_cqur/utils/app_log.dart';
import 'package:di_cqur/utils/extensions.dart';
import 'package:di_cqur/widget/custom_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../cubits/controls/controls_cubit.dart';
import '../../../cubits/sync_time/sync_time_cubit.dart';

class SyncTimeScreen extends StatefulWidget {
  final String simNumber;

  const SyncTimeScreen({required this.simNumber, super.key});

  @override
  State<SyncTimeScreen> createState() => _SyncTimeScreenState();
}

class _SyncTimeScreenState extends State<SyncTimeScreen> {
  Timer? _timer;
  DateTime _currentTime = DateTime.now();
  SyncTimeData? _lastSync;

  @override
  void initState() {
    super.initState();
    _startClock();
    _loadLastSync();
    // Check if there is an ongoing sync
    context.read<SyncTimeCubit>().checkStatus(widget.simNumber, ConfigType.time);
  }

  void _startClock() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;

      setState(() {
        _currentTime = DateTime.now();
      });
    });
  }

  Future<void> _loadLastSync() async {
    try {
      final value = await AppPreferences.getSyncTime(widget.simNumber);

      if (!mounted || value.trim().isEmpty || value == "Not Synced") {
        return;
      }

      final syncData = SyncTimeData.tryParse(value);

      if (syncData == null) {
        safePrint('Invalid saved sync time: $value');
        return;
      }

      setState(() {
        _lastSync = syncData;
      });

      safePrint('Restored Sync Time: ${syncData.payload}');
    } catch (error, stackTrace) {
      safePrint('Failed to load sync time: $error');
      safePrint(stackTrace);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = (date.year % 100).toString().padLeft(2, '0');

    return '$day.$month.$year';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');

    return '$hour:$minute:$second';
  }

  int _getDayNumber(DateTime date) {
    return date.weekday == DateTime.sunday ? 1 : date.weekday + 1;
  }

  String _getDayName(int dayNumber) {
    const days = <String>[
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];

    if (dayNumber < 1 || dayNumber > 7) {
      return 'Sunday';
    }

    return days[dayNumber - 1];
  }

  SyncTimeData _createSyncData() {
    final now = DateTime.now();

    return SyncTimeData(
      date: _formatDate(now),
      time: _formatTime(now),
      dayNumber: _getDayNumber(now),
    );
  }

  Future<void> _syncTime() async {
    final cubit = context.read<SyncTimeCubit>();
    if (cubit.state.getStatus(widget.simNumber, ConfigType.time) == SyncStatus.syncing || !mounted) {
      return;
    }

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Sync Time',
      message: 'Are you sure you want to synchronize the device time? This will send an SMS to the panel.',
      okText: 'Sync Now',
      icon: Icons.sync_rounded,
    );

    if (confirmed != true) return;

    final syncData = _createSyncData();

    try {
      final controlCubit = context.read<ControlCubit>();

      // Start sync in cubit (handles 90s timer and status)
      cubit.startSync(widget.simNumber, ConfigType.time);

      controlCubit.syncTime(widget.simNumber, syncData.payload);

      // We still save the time string locally so we know what we sent
      await AppPreferences.setSyncTime(widget.simNumber, syncData.payload);

      setState(() {
        _lastSync = syncData;
      });
    } catch (error, stackTrace) {
      safePrint('Time synchronization failed: $error');
      safePrint(stackTrace);

      if (!mounted) return;
      _showError();
    }
  }

  void _showSuccess() {
    final colors = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          backgroundColor: colors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: colors.onPrimary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Time synchronized successfully.',
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  void _showError() {
    final colors = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          backgroundColor: colors.error,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              Icon(Icons.error_outline_rounded, color: colors.onError),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Unable to synchronize device time.',
                  style: TextStyle(
                    color: colors.onError,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CustomScaffold(
      title: 'Sync Time',
      body: BlocConsumer<SyncTimeCubit, SyncTimeState>(
        listener: (context, state) {
          final status = state.getStatus(widget.simNumber, ConfigType.time);
          if (status == SyncStatus.updated) {
            _showSuccess();
            _loadLastSync();
          } else if (status == SyncStatus.failed) {
            _showError();
          }
        },
        builder: (context, state) {
          final status = state.getStatus(widget.simNumber, ConfigType.time);
          final isSyncing = status == SyncStatus.syncing;

          return LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth >= 600 ? 48.0 : 20.0;

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  20,
                  horizontalPadding,
                  32,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Column(
                      children: [
                        _CurrentTimeCard(
                          currentTime: _currentTime,
                          date: _formatDate(_currentTime),
                          time: _formatTime(_currentTime),
                          day: _getDayName(_getDayNumber(_currentTime)),
                        ),
                        28.verticalSpace,
                        _SyncIllustration(color: colors.primary),
                        24.verticalSpace,
                        _InfoCard(colorScheme: colors),
                        20.verticalSpace,
                        _SyncButton(
                          status: status,
                          onPressed: _syncTime,
                        ),
                        if (_lastSync != null) ...[
                          24.verticalSpace,
                          _LastSyncCard(
                            syncData: _lastSync!,
                            status: status,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class SyncTimeData {
  final String date;
  final String time;
  final int dayNumber;

  const SyncTimeData({
    required this.date,
    required this.time,
    required this.dayNumber,
  });

  String get payload => '$date,$time,$dayNumber';

  static SyncTimeData? tryParse(String value) {
    final parts = value.split(',');

    if (parts.length != 3) {
      return null;
    }

    final date = parts[0].trim();
    final time = parts[1].trim();
    final dayNumber = int.tryParse(parts[2].trim());

    if (date.isEmpty ||
        time.isEmpty ||
        dayNumber == null ||
        dayNumber < 1 ||
        dayNumber > 7) {
      return null;
    }

    return SyncTimeData(date: date, time: time, dayNumber: dayNumber);
  }
}

class _CurrentTimeCard extends StatelessWidget {
  final DateTime currentTime;
  final String date;
  final String time;
  final String day;

  const _CurrentTimeCard({
    required this.currentTime,
    required this.date,
    required this.time,
    required this.day,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.primary, colors.primary.withValues(alpha: 0.82)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.20),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 18,
                color: colors.onPrimary.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 8),
              Text(
                'CURRENT DEVICE TIME',
                style: TextStyle(
                  color: colors.onPrimary.withValues(alpha: 0.85),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            time,
            style: TextStyle(
              color: colors.onPrimary,
              fontSize: 42,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _TimeChip(icon: Icons.calendar_today_rounded, text: date),
              _TimeChip(icon: Icons.event_rounded, text: day),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TimeChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.onPrimary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.onPrimary.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.onPrimary.withValues(alpha: 0.85)),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: colors.onPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SyncIllustration extends StatelessWidget {
  final Color color;

  const _SyncIllustration({required this.color});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 185,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 175,
            height: 175,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.05),
            ),
          ),
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.08),
            ),
          ),
          Container(
            width: 108,
            height: 108,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.surface,
              border: Border.all(color: color.withValues(alpha: 0.12)),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.14),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(Icons.schedule_rounded, size: 58, color: color),
          ),
          Positioned(
            top: 12,
            right: 88,
            child: _FloatingIcon(icon: Icons.sync_rounded, color: color),
          ),
          Positioned(
            bottom: 12,
            left: 86,
            child: _FloatingIcon(icon: Icons.access_time_rounded, color: color),
          ),
        ],
      ),
    );
  }
}

class _FloatingIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _FloatingIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.20), blurRadius: 12),
        ],
      ),
      child: Icon(icon, size: 19, color: colors.onPrimary),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final ColorScheme colorScheme;

  const _InfoCard({required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.info_outline_rounded, color: colorScheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Synchronize device clock',
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'The current date and time will be sent to the connected device.',
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SyncButton extends StatelessWidget {
  final SyncStatus status;
  final VoidCallback onPressed;

  const _SyncButton({required this.status, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isSyncing = status == SyncStatus.syncing;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed: isSyncing ? null : onPressed,
        icon: isSyncing
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: colors.onPrimary,
                ),
              )
            : const Icon(Icons.sync_rounded, size: 22),
        label: Text(
          isSyncing ? 'Synchronizing...' : 'Sync Current Time',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class _LastSyncCard extends StatelessWidget {
  final SyncTimeData syncData;
  final SyncStatus status;

  const _LastSyncCard({required this.syncData, required this.status});

  String _getDayName(int dayNumber) {
    const days = <String>[
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];

    return days[dayNumber - 1];
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    
    Color statusColor = Colors.green;
    IconData statusIcon = Icons.check_circle_rounded;
    String statusText = 'Updated';
    
    if (status == SyncStatus.syncing) {
       statusColor = colors.primary;
       statusIcon = Icons.sync_rounded;
       statusText = 'Syncing...';
    } else if (status == SyncStatus.failed) {
       statusColor = colors.error;
       statusIcon = Icons.error_rounded;
       statusText = 'Failed';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  statusIcon,
                  color: statusColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last Synchronization',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _DetailItem(
                  icon: Icons.calendar_month_rounded,
                  label: 'Date',
                  value: syncData.date,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DetailItem(
                  icon: Icons.access_time_rounded,
                  label: 'Time',
                  value: syncData.time,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _DetailItem(
                  icon: Icons.today_rounded,
                  label: 'Day',
                  value: _getDayName(syncData.dayNumber),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DetailItem(
                  icon: Icons.tag_rounded,
                  label: 'Day Number',
                  value: syncData.dayNumber.toString(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: colors.primary),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
