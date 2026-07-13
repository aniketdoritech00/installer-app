import 'dart:ui';
import 'package:di_cqur/views/settings/widgte/appbar_with_subtitle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/controls/controls_cubit.dart';

class ZoneButtonConfig {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback action;

  ZoneButtonConfig({
    required this.label,
    required this.color,
    required this.icon,
    required this.action,
  });
}

class ZoneSettings extends StatefulWidget {
  final String siteName;
  final String phoneNo;
  final int zoneNumber;

  const ZoneSettings({
    super.key,
    required this.siteName,
    required this.phoneNo,
    required this.zoneNumber,
  });
  @override
  State<ZoneSettings> createState() => _ZoneSettingsState();
}

class _ZoneSettingsState extends State<ZoneSettings> {
  String _selectedButton = '';
  bool isHooterOn = true;
  bool isZoneOn = true;

  @override
  void initState() {
    final cubit = context.read<ControlCubit>();
    cubit.loadPropertyChange();
    cubit.loadPropertyTypeChange(); // load once here

    super.initState();
  }

  Widget _glassButton(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
    bool isDark,
    bool isSelected,
  ) {
    bool isPressed = _selectedButton == label;

    return GestureDetector(
      onTapDown: (_) => setState(() => _selectedButton = label),
      onTapUp: (_) => Future.delayed(
        const Duration(milliseconds: 400),
        () => setState(() => _selectedButton = ''),
      ),
      onTapCancel: () => setState(() => _selectedButton = ''),
      onTap: onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 150),
        scale: isPressed ? 0.95 : 1.0,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: isPressed ? 0.85 : 1.0,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withOpacity(0.9)
                      : isDark
                      ? Colors.white.withOpacity(0.08)
                      : Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.35),
                      blurRadius: 18,
                      offset: const Offset(4, 8),
                    ),
                    BoxShadow(
                      color: Colors.white.withOpacity(0.15),
                      blurRadius: 6,
                      spreadRadius: 2,
                      offset: const Offset(2, 4),
                    ),
                    isDark
                        ? const BoxShadow(
                            color: Colors.black26,
                            blurRadius: 25,
                            offset: Offset(0, 10),
                          )
                        : BoxShadow(
                            color: Colors.white.withOpacity(0.6),
                            blurRadius: 10,
                            offset: const Offset(-4, -4),
                          ),
                  ],
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 38,
                        color: isSelected ? Colors.white : color,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? Colors.white : Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusCard(ControlState state, bool isDark, ColorScheme colors) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withOpacity(0.15)
                : Colors.white.withOpacity(0.9),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.3)
                  : Colors.black.withOpacity(0.1),
              width: 0.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(Icons.lock_open, size: 40, color: state.statusColor),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "ZONE STATUS",
                    style: TextStyle(
                      color: isDark ? Colors.white70 : colors.onBackground,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),

                  Text(
                    state.isLoading ? 'Loading...' : state.status,
                    style: TextStyle(
                      color: state.statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ControlCubit, ControlState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          });
        }
      },
      builder: (context, state) {
        final cubit = context.read<ControlCubit>();
        final colors = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        // final buttonColors = {
        //   'Disable ': Colors.green,
        //   'Instant': Colors.blue,
        //   'Delayed': Colors.red,
        //   'Fire': colors.primary,
        //   'Auto Config ': Colors.green,
        //   'Tilt Sensor': Colors.blue,
        //   'Vibration Sensor': Colors.red,
        //   'Tilt+vibration': colors.primary,
        //   'Switch Mode ': Colors.green,
        //   'Hooter': Colors.blue,
        // };
        //
        // final icons = {
        //   'Arm': Icons.lock,
        //   'Disarm': Icons.lock_open,
        //   'Panic': Icons.warning_amber_rounded,
        //   'Reset': Icons.restart_alt,
        // };
        //
        // final actions = {
        //   'Arm': () => cubit.arm(widget.phoneNo),
        //   'Disarm': () => cubit.disarm(widget.phoneNo),
        //   'Panic': () => cubit.panic(widget.phoneNo),
        //   'Reset': () => cubit.reset(widget.phoneNo),
        // };
        final buttons = <ZoneButtonConfig>[
          ZoneButtonConfig(
            label: 'Disable',
            color: Colors.green,
            icon: Icons.block,
            action: () {
              cubit.zoneDisable(widget.phoneNo, widget.zoneNumber);
              cubit.savePropertyTypeChange('Disable');
            },
          ),
          ZoneButtonConfig(
            label: 'Instant',
            color: Colors.blue,
            icon: Icons.flash_on,
            action: () => cubit.zoneInstant(widget.phoneNo, widget.zoneNumber),
          ),
          ZoneButtonConfig(
            label: 'Delayed',
            color: Colors.red,
            icon: Icons.timer,
            action: () => cubit.zoneDelayed(widget.phoneNo, widget.zoneNumber),
          ),
          ZoneButtonConfig(
            label: 'Fire',
            color: colors.primary,
            icon: Icons.local_fire_department,
            action: () => cubit.fireMode(widget.phoneNo, widget.zoneNumber),
          ),
          ZoneButtonConfig(
            label: 'Auto Config',
            color: Colors.green,
            icon: Icons.settings_backup_restore,
            action: () => cubit.autoConfig(widget.phoneNo, widget.zoneNumber),
          ),
          ZoneButtonConfig(
            label: 'Tilt Sensor',
            color: Colors.blue,
            icon: Icons.screen_rotation,
            action: () => cubit.tiltSensor(widget.phoneNo, widget.zoneNumber),
          ),
          ZoneButtonConfig(
            label: 'Vibration Sensor',
            color: Colors.red,
            icon: Icons.vibration,
            action: () =>
                cubit.vibrationSensor(widget.phoneNo, widget.zoneNumber),
          ),
          ZoneButtonConfig(
            label: 'Tilt + Vibration',
            color: colors.primary,
            icon: Icons.motion_photos_on,
            action: () =>
                cubit.tiltVibration(widget.phoneNo, widget.zoneNumber),
          ),
          ZoneButtonConfig(
            label: 'Switch Mode',
            color: Colors.green,
            icon: Icons.swap_horiz,
            action: () => cubit.switchMode(widget.phoneNo, widget.zoneNumber),
          ),
          ZoneButtonConfig(
            label: 'Hooter',
            color: Colors.blue,
            icon: Icons.volume_up,
            action: () => cubit.hooter(widget.phoneNo, widget.zoneNumber),
          ),
        ];

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            title: AppBarTitleWithSubtitle(
              title: 'Zone Settings',
              subtitle: widget.siteName,
            ),

            //Text("Zone Setting"),
            elevation: 0,
          ),
          body: SafeArea(
            top: false,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [
                          colors.primaryContainer.withOpacity(0.6),
                          colors.background,
                        ]
                      : [const Color(0xFFE3F2FD), Colors.white],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 100, 16, 16),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _statusCard(state, isDark, colors),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 20)),

                    /// BUTTON GRID
                    SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final btn = buttons[index];
                        return _glassButton(
                          context,
                          btn.label,
                          btn.icon,
                          btn.color,
                          btn.action,
                          isDark,
                          _selectedButton == btn.label,
                        );
                      }, childCount: buttons.length),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 18,
                            crossAxisSpacing: 18,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
