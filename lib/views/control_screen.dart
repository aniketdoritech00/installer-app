import 'package:di_cqur/utils/app_exports.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/controls/controls_cubit.dart';
import '../db/db_model/settings_model/zone_status_check.dart';
import '../repository/zone_status_repo.dart';

class ControlScreen extends StatefulWidget {
  final String phoneNo;
  final String deviceName;

  const ControlScreen({
    super.key,
    required this.phoneNo,
    required this.deviceName,
  });

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  String _selectedButton = '';
  List<ZoneSetting> zones = [];

  @override
  void initState() {
    super.initState();
    context.read<ControlCubit>().loadStatus();
  }

  Future<void> openZoneSettings() async {
    final result = await showZoneSettingBottomSheet(
      context: context,
      zones: zones,
    );

    if (result != null) {
      for (var zone in result) {
        await ZoneStatusRepository().insertZone(zone);
      }
      setState(() {
        zones = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocConsumer<ControlCubit, ControlState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(child: Text(state.errorMessage!)),
                  ],
                ),
                backgroundColor: Colors.red.shade800,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
          });
        }
      },
      builder: (context, state) {
        final cubit = context.read<ControlCubit>();

        final actions = {
          'Panic': () {
            HapticFeedback.heavyImpact();
            cubit.panic(widget.phoneNo);
          },
          'Reset': () {
            HapticFeedback.mediumImpact();
            cubit.reset(widget.phoneNo);
          },
        };

        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: colors.onSurface, size: 22),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context);
              },
            ),
            title: Text(
              'Control Panel',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
            elevation: 0,
            backgroundColor: Colors.transparent,
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 15),
                _buildHeroCard(colors),
                const SizedBox(height: 24),

                // Action Buttons Row
                Row(
                  children: [
                    Expanded(
                      child: _buildActionButton(
                        label: 'Panic',
                        icon: Icons.warning_amber_rounded,
                        color: Colors.redAccent,
                        onTap: actions['Panic']!,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildActionButton(
                        label: 'Reset',
                        icon: Icons.restart_alt_rounded,
                        color: colors.primary,
                        onTap: actions['Reset']!,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),
                _buildSectionHeader('System Controls', colors),

                // Grouped Switches
                Container(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.outlineVariant.commonOpacity(0.6)),
                    boxShadow: [
                      BoxShadow(
                        color: colors.shadow.commonOpacity(0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Column(
                      children: [
                        _buildSwitchTile(
                          title: 'ARM / DISARM',
                          subtitle: state.isArmed ? 'System is Armed' : 'System is Disarmed',
                          icon: !state.isArmed ? Icons.security_rounded : Icons.gpp_good_outlined,
                          iconColor: !state.isArmed ? Colors.red : Colors.green,
                          value: state.isArmed,
                          onChanged: (val) {
                            HapticFeedback.selectionClick();
                            if (val) {
                              cubit.arm(widget.phoneNo);
                            } else {
                              cubit.disarm(widget.phoneNo);
                            }
                          },
                        ),
                        Divider(height: 1, color: colors.outlineVariant.commonOpacity(0.5), indent: 56),
                        _buildSwitchTile(
                          title: 'Hooter Control',
                          subtitle: state.isHooterOn ? 'Hooter is ON' : 'Hooter is OFF',
                          icon: state.isHooterOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                          iconColor: state.isHooterOn ? Colors.orange : colors.onSurfaceVariant,
                          value: state.isHooterOn,
                          onChanged: (val) {
                            HapticFeedback.selectionClick();
                            cubit.hooterOnOff(widget.phoneNo, val);
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // UI Components
  // ---------------------------------------------------------------------------

  Widget _buildHeroCard(ColorScheme colors) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade700, Colors.blue.shade400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.commonOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.commonOpacity(0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.router_rounded, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.deviceName.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "SIM: ${widget.phoneNo}",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.commonOpacity(0.9),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    bool isPressed = _selectedButton == label;
    final colors = Theme.of(context).colorScheme;

    return GestureDetector(
      onTapDown: (_) => setState(() => _selectedButton = label),
      onTapUp: (_) => Future.delayed(const Duration(milliseconds: 150), () => setState(() => _selectedButton = '')),
      onTapCancel: () => setState(() => _selectedButton = ''),
      onTap: onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 100),
        scale: isPressed ? 0.94 : 1.0,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 100),
          opacity: isPressed ? 0.8 : 1.0,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 24),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.commonOpacity(0.3), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: color.commonOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.commonOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 32, color: color),
                ),
                const SizedBox(height: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, ColorScheme colors) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: colors.onSurfaceVariant.commonOpacity(0.8),
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.commonOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: value,
                onChanged: onChanged,
                activeColor: colors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Zone Settings Bottom Sheet
  // ---------------------------------------------------------------------------

  Future<List<ZoneSetting>?> showZoneSettingBottomSheet({
    required BuildContext context,
    required List<ZoneSetting> zones,
  }) {
    final List<ZoneSetting> localZones = zones
        .map((z) => ZoneSetting(
      index: z.index,
      name: z.name,
      enabled: z.enabled,
      simNumber: widget.phoneNo,
    ))
        .toList();

    return showModalBottomSheet<List<ZoneSetting>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;

        return Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: SafeArea(
            top: false,
            child: StatefulBuilder(
              builder: (context, setModalState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag Handle
                    Container(
                      width: 40,
                      height: 5,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: colors.outlineVariant.commonOpacity(0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    Text(
                      'Zone Settings',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: colors.onSurface),
                    ),
                    const SizedBox(height: 16),

                    if (localZones.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Text("No zones available", style: TextStyle(color: colors.onSurfaceVariant)),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: localZones.length,
                          separatorBuilder: (_, __) => Divider(height: 1, color: colors.outlineVariant.commonOpacity(0.3)),
                          itemBuilder: (context, i) {
                            final zone = localZones[i];
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              leading: CircleAvatar(
                                backgroundColor: colors.primary.commonOpacity(0.1),
                                child: Text(zone.index.toString(), style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold)),
                              ),
                              title: Text(zone.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              trailing: Switch.adaptive(
                                value: zone.enabled,
                                activeColor: colors.primary,
                                onChanged: (value) {
                                  setModalState(() => zone.enabled = value);
                                },
                              ),
                            );
                          },
                        ),
                      ),

                    const SizedBox(height: 24),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(context, localZones),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              backgroundColor: colors.primary,
                              foregroundColor: colors.onPrimary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            child: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}