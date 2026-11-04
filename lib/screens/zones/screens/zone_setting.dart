import 'dart:ui';

import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';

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
  @override
  void initState() {
    final cubit = context.read<ControlCubit>();
    cubit.loadPropertyChange();
    cubit.loadPropertyTypeChange();

    super.initState();
  }

  Widget _statusCard(ControlState state, bool isDark, ColorScheme colors) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: CommonContainer(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.commonOpacity(0.15)
                : Colors.white.commonOpacity(0.9),
            border: Border.all(
              color: isDark
                  ? Colors.white.commonOpacity(0.3)
                  : Colors.black.commonOpacity(0.1),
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
                      color: isDark ? Colors.white70 : colors.onSurface,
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

        final buttons = <ZoneButtonConfig>[
          ZoneButtonConfig(
            label: 'Disable',
            color: Colors.green,
            icon: Icons.block,
            action: () {
              sl<PanelCommandService>().zoneDisable(
                widget.phoneNo,
                widget.zoneNumber,
              );
              cubit.savePropertyTypeChange('Disable');
            },
          ),
          ZoneButtonConfig(
            label: 'Instant',
            color: Colors.blue,
            icon: Icons.flash_on,
            action: () => sl<PanelCommandService>().zoneInstant(
              widget.phoneNo,
              widget.zoneNumber,
            ),
          ),
          ZoneButtonConfig(
            label: 'Delayed',
            color: Colors.red,
            icon: Icons.timer,
            action: () => sl<PanelCommandService>().zoneDelayed(
              widget.phoneNo,
              widget.zoneNumber,
            ),
          ),
          ZoneButtonConfig(
            label: 'Fire',
            color: colors.primary,
            icon: Icons.local_fire_department,
            action: () => sl<PanelCommandService>().fireMode(
              widget.phoneNo,
              widget.zoneNumber,
            ),
          ),
          ZoneButtonConfig(
            label: 'Auto Config',
            color: Colors.green,
            icon: Icons.settings_backup_restore,
            action: () => sl<PanelCommandService>().autoConfig(
              widget.phoneNo,
              widget.zoneNumber,
            ),
          ),
          ZoneButtonConfig(
            label: 'Tilt Sensor',
            color: Colors.blue,
            icon: Icons.screen_rotation,
            action: () => sl<PanelCommandService>().tiltSensor(
              widget.phoneNo,
              widget.zoneNumber,
            ),
          ),
          ZoneButtonConfig(
            label: 'Vibration Sensor',
            color: Colors.red,
            icon: Icons.vibration,
            action: () => sl<PanelCommandService>().vibrationSensor(
              widget.phoneNo,
              widget.zoneNumber,
            ),
          ),
          ZoneButtonConfig(
            label: 'Tilt + Vibration',
            color: colors.primary,
            icon: Icons.motion_photos_on,
            action: () => sl<PanelCommandService>().tiltVibration(
              widget.phoneNo,
              widget.zoneNumber,
            ),
          ),
          ZoneButtonConfig(
            label: 'Switch Mode',
            color: Colors.green,
            icon: Icons.swap_horiz,
            action: () => sl<PanelCommandService>().switchMode(
              widget.phoneNo,
              widget.zoneNumber,
            ),
          ),
          ZoneButtonConfig(
            label: 'Hooter',
            color: Colors.blue,
            icon: Icons.volume_up,
            action: () => sl<PanelCommandService>().hooterZone(
              widget.phoneNo,
              widget.zoneNumber,
            ),
          ),
        ];

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            title: AppBarTitleWithSubtitle(
              title: 'Zone Settings',
              subtitle: widget.siteName,
            ),
            elevation: 0,
          ),
          body: SafeArea(
            top: false,
            child: CommonContainer(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [
                          colors.primaryContainer.commonOpacity(0.6),
                          colors.surface,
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
                    SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final btn = buttons[index];
                        return CommandGlassButton(
                          label: btn.label,
                          icon: btn.icon,
                          color: btn.color,
                          onPressed: btn.action,
                          expanded: true,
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
