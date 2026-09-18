import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/utils/app_exports.dart';
import '../../../db/db_model/settings_model/zone_master_model.dart';
import '../../../db/db_model/settings_model/zone_property_config_model.dart';
import '../../../repository/zone_property_config_repo.dart';

// ─────────────────────────────────────────────────────────────────────────────
// CODE TABLES — from your spec
// ─────────────────────────────────────────────────────────────────────────────
class ZoneModeOption {
  final String label;
  final int code;

  const ZoneModeOption(this.label, this.code);
}

class ZonePropertyCodes {
  static const List<ZoneModeOption> zoneModes = [
    ZoneModeOption('Disable Zone', 0),
    ZoneModeOption('Instant zones', 1),
    ZoneModeOption('Delayed zone', 2),
    ZoneModeOption('Fire Zone', 3),
    ZoneModeOption('Auto configure', 4),
    ZoneModeOption('Tilt sensor', 5),
    ZoneModeOption('Vibration sensor', 6),
    ZoneModeOption('Tilt + vibration', 7),
    ZoneModeOption('Switch mode', 8),
    ZoneModeOption('Hooter', 9),
  ];

  static const List<ZoneModeOption> responseTimes = [
    ZoneModeOption('50 ms', 0),
    ZoneModeOption('100 ms', 1),
    ZoneModeOption('250 ms', 2),
    ZoneModeOption('500 ms', 3),
    ZoneModeOption('750 ms', 4),
  ];

  static const List<ZoneModeOption> zoneTypes = [
    ZoneModeOption('24 Hr', 0),
    ZoneModeOption('Armed', 1),
  ];

  static const List<String> numberOfZones = ["8", "16", "24", "32", "40"];
}

// ─────────────────────────────────────────────────────────────────────────────
// PAGE
// ─────────────────────────────────────────────────────────────────────────────
class ZonePropertySettingPage extends StatefulWidget {
  final int siteId;
  final String phoneNo;
  final String siteName;

  const ZonePropertySettingPage({
    super.key,
    required this.siteId,
    required this.phoneNo,
    required this.siteName,
  });

  @override
  State<ZonePropertySettingPage> createState() =>
      _ZonePropertySettingPageState();
}

class _ZonePropertySettingPageState extends State<ZonePropertySettingPage> {
  final ZonePropertyConfigRepository _configRepo =
      ZonePropertyConfigRepository();

  // Local working copy keyed by zoneIndex — loaded from DB, edited live,
  // saved back to DB on submit.
  Map<int, ZonePropertyConfigModel> _configs = {};
  bool _configsLoaded = false;

  @override
  void initState() {
    super.initState();
    context.read<ZoneCubit>().loadZones(widget.siteId);
    _loadConfigs();
  }

  Future<void> _loadConfigs() async {
    final configs = await _configRepo.getConfigsBySite(widget.siteId);
    setState(() {
      _configs = configs;
      _configsLoaded = true;
    });
  }

  // Returns existing config for a zone, or a fresh empty one if none saved yet
  ZonePropertyConfigModel _configFor(int zoneIndex) {
    return _configs[zoneIndex] ??
        ZonePropertyConfigModel(siteId: widget.siteId, zoneIndex: zoneIndex);
  }

  void _updateConfig(int zoneIndex, ZonePropertyConfigModel updated) {
    setState(() => _configs[zoneIndex] = updated);
  }

  // ── Command builder ────────────────────────────────────────────────────
  // Builds an N-char block: digit at zoneIndex position if set, else '*'
  String _buildBlock(
    List<ZoneMasterModel> zones,
    int? Function(ZonePropertyConfigModel) selector,
  ) {
    if (zones.isEmpty) return '';
    final int maxIndex = zones
        .map((z) => z.zoneIndex ?? 0)
        .fold(0, (a, b) => a > b ? a : b);

    final buffer = StringBuffer();
    for (int i = 1; i <= maxIndex; i++) {
      final config = _configs[i];
      final value = config != null ? selector(config) : null;
      buffer.write(value != null ? value.toString() : '*');
    }
    return buffer.toString();
  }

  String _buildFullCommand(List<ZoneMasterModel> zones) {
    final wiredModeBlock = _buildBlock(zones, (c) => c.zoneMode);
    final rfModeBlock = _buildBlock(zones, (c) => c.rfZoneMode);
    final wiredResponseBlock = _buildBlock(zones, (c) => c.responseTime);
    final wiredTypeBlock = _buildBlock(zones, (c) => c.zoneType);
    final rfTypeBlock = _buildBlock(zones, (c) => c.rfZoneType);

    return [
      wiredModeBlock,
      rfModeBlock,
      wiredResponseBlock,
      wiredTypeBlock,
      rfTypeBlock,
    ].join(',');
  }

  void _copyCommand(String command) {
    Clipboard.setData(ClipboardData(text: command));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Command copied to clipboard'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _saveAllConfigs(String commandPreview) async {
    try {
      context.read<ControlCubit>().zonePropertyUpdate(
        widget.phoneNo,
        commandPreview,
      );
      await _configRepo.saveAllConfigs(_configs.values.toList());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Zone configuration saved'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: 'Zone Property Setting',
          subtitle: widget.siteName,
        ),

        // const Text(
        //   'Zone Property Setting',
        //   style: TextStyle(fontWeight: FontWeight.w600),
        // ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                scheme.primary.withOpacity(0.08),
                scheme.secondary.withOpacity(0.08),
              ],
            ),
          ),
          child: BlocBuilder<ZoneCubit, ZoneState>(
            builder: (context, state) {
              if (state is ZoneLoading || !_configsLoaded) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is! ZoneLoaded) {
                return const SizedBox();
              }
              
              if (state.siteId != widget.siteId) {
                // If the loaded zones are for a different site, trigger a reload for the correct site
                context.read<ZoneCubit>().loadZones(widget.siteId);
                return const Center(child: CircularProgressIndicator());
              }

              // ── SORTED ZONES ──────────────────────────────────────────
              final zones = List<ZoneMasterModel>.from(
                state.zones,
              )..sort((a, b) => (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));

              // ── ACTIVE ZONES ONLY ─────────────────────────────────────
              final activeZones = zones
                  .where((z) => (z.isActive ?? false))
                  .toList();

              if (activeZones.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.sensors_off_rounded,
                        size: 64,
                        color: theme.disabledColor,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No active zones found',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.disabledColor,
                        ),
                      ),
                    ],
                  ),
                );
              }

              final commandPreview = _buildFullCommand(activeZones);
              return DefaultTabController(
                length: 2,
                child: Column(
                  children: [
                    // 1. Header Section
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: _HeaderCard(zoneCount: activeZones.length),
                    ),

                    // 2. Beautiful Pill-Style TabBar Container
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(
                        4,
                      ), // Gives breathing room for the indicator pill
                      decoration: BoxDecoration(
                        color:
                            scheme.surfaceContainerHighest ??
                            scheme.surfaceVariant.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: TabBar(
                        // Smooth stretching indicator behavior
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        // Removes the ugly bottom border line
                        splashFactory: NoSplash.splashFactory,
                        // Removes harsh rectangular ink ripples
                        // Styling the selected tab
                        indicator: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: scheme.primary.withOpacity(0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        labelColor: scheme.onPrimary,
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 0.5,
                        ),

                        // Styling unselected tabs
                        unselectedLabelColor: scheme.onSurfaceVariant,
                        unselectedLabelStyle: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),

                        tabs: const [
                          Tab(
                            height: 48,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.cable_rounded, size: 18),
                                SizedBox(width: 8),
                                Text("Wired Zones"),
                              ],
                            ),
                          ),
                          Tab(
                            height: 48,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.wifi_tethering_rounded, size: 18),
                                SizedBox(width: 8),
                                Text("RF Zones"),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    Expanded(
                      child: TabBarView(
                        children: [
                          /// WIRED TAB
                          ListView(
                            padding: const EdgeInsets.all(12),
                            children: [
                              ...activeZones.map((zone) {
                                final idx = zone.zoneIndex ?? 0;
                                final config = _configFor(idx);

                                return _ZoneRow(
                                  zone: zone,
                                  accent: scheme.primary,
                                  showResponseTime: true,
                                  selectedMode: config.zoneMode,
                                  selectedResponseTime: config.responseTime,
                                  selectedType: config.zoneType,
                                  onModeChanged: (v) => _updateConfig(
                                    idx,
                                    config.copyWith(
                                      zoneMode: v,
                                      clearZoneMode: v == null,
                                    ),
                                  ),
                                  onResponseTimeChanged: (v) => _updateConfig(
                                    idx,
                                    config.copyWith(
                                      responseTime: v,
                                      clearResponseTime: v == null,
                                    ),
                                  ),
                                  onTypeChanged: (v) => _updateConfig(
                                    idx,
                                    config.copyWith(
                                      zoneType: v,
                                      clearZoneType: v == null,
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),

                          /// RF TAB
                          ListView(
                            padding: const EdgeInsets.all(12),
                            children: [
                              ...activeZones.map((zone) {
                                final idx = zone.zoneIndex ?? 0;
                                final config = _configFor(idx);

                                return _ZoneRow(
                                  zone: zone,
                                  accent: Colors.teal,
                                  showResponseTime: false,
                                  selectedMode: config.rfZoneMode,
                                  selectedResponseTime: null,
                                  selectedType: config.rfZoneType,
                                  onModeChanged: (v) => _updateConfig(
                                    idx,
                                    config.copyWith(
                                      rfZoneMode: v,
                                      clearRfZoneMode: v == null,
                                    ),
                                  ),
                                  onResponseTimeChanged: null,
                                  onTypeChanged: (v) => _updateConfig(
                                    idx,
                                    config.copyWith(
                                      rfZoneType: v,
                                      clearRfZoneType: v == null,
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ],
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                        height: 56,
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => _saveAllConfigs(commandPreview),
                          child: const Text('Save Zone Configuration'),
                        ),
                      ),
                    ),
                  ],
                ),
              );
              // return ListView(
              //   padding: const EdgeInsets.all(12),
              //   children: [
              //     _HeaderCard(zoneCount: activeZones.length),
              //     const SizedBox(height: 20),
              //
              //     // ── SECTION 1: WIRED ZONES ─────────────────────────────
              //     _SectionLabel(
              //       icon: Icons.cable_rounded,
              //       title: 'Wired Zones',
              //       count: activeZones.length,
              //       color: scheme.primary,
              //     ),
              //     const SizedBox(height: 12),
              //     ...activeZones.map((zone) {
              //       final idx = zone.zoneIndex ?? 0;
              //       final config = _configFor(idx);
              //       return _ZoneRow(
              //         zone: zone,
              //         accent: scheme.primary,
              //         showResponseTime: true,
              //         selectedMode: config.zoneMode,
              //         selectedResponseTime: config.responseTime,
              //         selectedType: config.zoneType,
              //         onModeChanged: (v) => _updateConfig(
              //           idx,
              //           config.copyWith(zoneMode: v, clearZoneMode: v == null),
              //         ),
              //         onResponseTimeChanged: (v) => _updateConfig(
              //           idx,
              //           config.copyWith(
              //             responseTime: v,
              //             clearResponseTime: v == null,
              //           ),
              //         ),
              //         onTypeChanged: (v) => _updateConfig(
              //           idx,
              //           config.copyWith(zoneType: v, clearZoneType: v == null),
              //         ),
              //       );
              //     }),
              //
              //     const SizedBox(height: 28),
              //
              //     // ── SECTION 2: RF ZONES ────────────────────────────────
              //     _SectionLabel(
              //       icon: Icons.wifi_tethering_rounded,
              //       title: 'RF Zones',
              //       count: activeZones.length,
              //       color: Colors.teal,
              //     ),
              //     const SizedBox(height: 12),
              //     ...activeZones.map((zone) {
              //       final idx = zone.zoneIndex ?? 0;
              //       final config = _configFor(idx);
              //       return _ZoneRow(
              //         zone: zone,
              //         accent: Colors.teal,
              //         showResponseTime: false,
              //         selectedMode: config.rfZoneMode,
              //         selectedResponseTime: null,
              //         selectedType: config.rfZoneType,
              //         onModeChanged: (v) => _updateConfig(
              //           idx,
              //           config.copyWith(
              //             rfZoneMode: v,
              //             clearRfZoneMode: v == null,
              //           ),
              //         ),
              //         onResponseTimeChanged: null,
              //         onTypeChanged: (v) => _updateConfig(
              //           idx,
              //           config.copyWith(
              //             rfZoneType: v,
              //             clearRfZoneType: v == null,
              //           ),
              //         ),
              //       );
              //     }),
              //
              //     // const SizedBox(height: 28),
              //     //
              //     // // ── LIVE COMMAND PREVIEW ───────────────────────────────
              //     // _CommandPreviewCard(
              //     //   command: commandPreview,
              //     //   onCopy: () => _copyCommand(commandPreview),
              //     // ),
              //
              //     const SizedBox(height: 24),
              //
              //     // ── SAVE / SUBMIT BUTTON ────────────────────────────────
              //     SizedBox(
              //       height: 56,
              //       child: ElevatedButton(
              //         onPressed: () => _saveAllConfigs(commandPreview),
              //         style: ElevatedButton.styleFrom(
              //           backgroundColor: scheme.primary,
              //           foregroundColor: scheme.onPrimary,
              //           shape: RoundedRectangleBorder(
              //             borderRadius: BorderRadius.circular(16),
              //           ),
              //           elevation: 2,
              //           shadowColor: scheme.primary.withOpacity(0.3),
              //         ),
              //         child: Row(
              //           mainAxisAlignment: MainAxisAlignment.center,
              //           children: [
              //             const Icon(Icons.save_rounded),
              //             const SizedBox(width: 10),
              //             const Text(
              //               'Save Zone Configuration',
              //               style: TextStyle(
              //                 fontSize: 16,
              //                 fontWeight: FontWeight.w600,
              //               ),
              //             ),
              //           ],
              //         ),
              //       ),
              //     ),
              //     const SizedBox(height: 20),
              //   ],
              // );
            },
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HEADER CARD
// ─────────────────────────────────────────────────────────────────────────────
class _HeaderCard extends StatelessWidget {
  final int zoneCount;

  const _HeaderCard({required this.zoneCount});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: scheme.surface.withOpacity(0.9),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.primary.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.settings_input_antenna_rounded,
                color: scheme.primary,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Configure Zone Properties',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$zoneCount active zone${zoneCount == 1 ? '' : 's'} loaded',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION LABEL
// ─────────────────────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  final Color color;

  const _SectionLabel({
    required this.icon,
    required this.title,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ZONE ROW — one card per zone, with mode / type / (response time) dropdowns
// ─────────────────────────────────────────────────────────────────────────────
class _ZoneRow extends StatelessWidget {
  final ZoneMasterModel zone;
  final Color accent;
  final bool showResponseTime;

  final int? selectedMode;
  final int? selectedResponseTime;
  final int? selectedType;

  final ValueChanged<int?>? onModeChanged;
  final ValueChanged<int?>? onResponseTimeChanged;
  final ValueChanged<int?>? onTypeChanged;

  const _ZoneRow({
    required this.zone,
    required this.accent,
    required this.showResponseTime,
    required this.selectedMode,
    required this.selectedResponseTime,
    required this.selectedType,
    required this.onModeChanged,
    required this.onResponseTimeChanged,
    required this.onTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final displayName = (zone.zoneLabel?.isNotEmpty ?? false)
        ? zone.zoneLabel!
        : (zone.zoneName ?? 'Zone ${zone.zoneIndex}');
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: scheme.outlineVariant.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: ExpansionTile(
        collapsedBackgroundColor: scheme.surface,
        backgroundColor: scheme.surfaceContainerHighest,
        collapsedIconColor: scheme.primary,
        iconColor: scheme.primary,
        textColor: scheme.onSurface,
        collapsedTextColor: scheme.onSurface,
        shape: const Border(),
        collapsedShape: const Border(),

        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),

        leading: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: accent.withOpacity(0.12),
            shape: BoxShape.circle,
            border: Border.all(color: accent.withOpacity(0.35)),
          ),
          child: Text(
            '${zone.zoneIndex}',
            style: TextStyle(fontWeight: FontWeight.bold, color: accent),
          ),
        ),

        title: Text(
          displayName,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),

        children: [
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _CodeDropdown(
                  label: 'Mode',
                  accent: accent,
                  options: ZonePropertyCodes.zoneModes,
                  value: selectedMode,
                  onChanged: onModeChanged,
                ),
              ),
              if (showResponseTime) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _CodeDropdown(
                    label: 'Resp. Time',
                    accent: accent,
                    options: ZonePropertyCodes.responseTimes,
                    value: selectedResponseTime,
                    onChanged: onResponseTimeChanged,
                  ),
                ),
              ],
              const SizedBox(width: 8),
              Expanded(
                child: _CodeDropdown(
                  label: 'Type',
                  accent: accent,
                  options: ZonePropertyCodes.zoneTypes,
                  value: selectedType,
                  onChanged: onTypeChanged,
                ),
              ),
            ],
          ),
        ],
      ),
      //  ),
    );
  }
}
// class _ZoneRow extends StatelessWidget {
//   final ZoneMasterModel zone;
//   final Color accent;
//   final bool showResponseTime;
//
//   final int? selectedMode;
//   final int? selectedResponseTime;
//   final int? selectedType;
//
//   final ValueChanged<int?>? onModeChanged;
//   final ValueChanged<int?>? onResponseTimeChanged;
//   final ValueChanged<int?>? onTypeChanged;
//
//   const _ZoneRow({
//     required this.zone,
//     required this.accent,
//     required this.showResponseTime,
//     required this.selectedMode,
//     required this.selectedResponseTime,
//     required this.selectedType,
//     required this.onModeChanged,
//     required this.onResponseTimeChanged,
//     required this.onTypeChanged,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final scheme = Theme.of(context).colorScheme;
//     final displayName = (zone.zoneLabel?.isNotEmpty ?? false)
//         ? zone.zoneLabel!
//         : (zone.zoneName ?? 'Zone ${zone.zoneIndex}');
//
//     return Card(
//       elevation: 1,
//       margin: const EdgeInsets.only(bottom: 12),
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//         side: BorderSide(color: scheme.outlineVariant, width: 1),
//       ),
//       child: Padding(
//         padding: const EdgeInsets.all(14),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // ── Zone identity badge ────────────────────────────────
//             Row(
//               children: [
//                 Container(
//                   width: 32,
//                   height: 32,
//                   alignment: Alignment.center,
//                   decoration: BoxDecoration(
//                     color: accent.withOpacity(0.12),
//                     shape: BoxShape.circle,
//                     border: Border.all(color: accent.withOpacity(0.3)),
//                   ),
//                   child: Text(
//                     '${zone.zoneIndex}',
//                     style: TextStyle(
//                       fontWeight: FontWeight.bold,
//                       color: accent,
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: Text(
//                     displayName,
//                     overflow: TextOverflow.ellipsis,
//                     style: TextStyle(
//                       fontWeight: FontWeight.w600,
//                       color: scheme.onSurface,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 12),
//
//             // ── Dropdown row: Mode | (Response time) | Type ─────────
//             Row(
//               children: [
//                 Expanded(
//                   child: _CodeDropdown(
//                     label: 'Mode',
//                     accent: accent,
//                     options: ZonePropertyCodes.zoneModes,
//                     value: selectedMode,
//                     onChanged: onModeChanged,
//                   ),
//                 ),
//                 if (showResponseTime) ...[
//                   const SizedBox(width: 8),
//                   Expanded(
//                     child: _CodeDropdown(
//                       label: 'Resp. Time',
//                       accent: accent,
//                       options: ZonePropertyCodes.responseTimes,
//                       value: selectedResponseTime,
//                       onChanged: onResponseTimeChanged,
//                     ),
//                   ),
//                 ],
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: _CodeDropdown(
//                     label: 'Type',
//                     accent: accent,
//                     options: ZonePropertyCodes.zoneTypes,
//                     value: selectedType,
//                     onChanged: onTypeChanged,
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// ─────────────────────────────────────────────────────────────────────────────
// CODE DROPDOWN — generic dropdown bound to a (label, code) option list
// ─────────────────────────────────────────────────────────────────────────────
class _CodeDropdown extends StatelessWidget {
  final String label;
  final Color accent;
  final List<ZoneModeOption> options;
  final int? value;
  final ValueChanged<int?>? onChanged;

  const _CodeDropdown({
    required this.label,
    required this.accent,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return DropdownButtonFormField<int>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 11),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: accent, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(Icons.arrow_drop_down_rounded, color: accent, size: 18),
      dropdownColor: scheme.surface,
      borderRadius: BorderRadius.circular(10),
      style: TextStyle(fontSize: 12, color: scheme.onSurface),
      hint: const Text('—', style: TextStyle(fontSize: 12)),
      items: options.map((opt) {
        return DropdownMenuItem<int>(
          value: opt.code,
          child: Text(
            opt.label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// COMMAND PREVIEW CARD — yellow box matching the reference image
// ─────────────────────────────────────────────────────────────────────────────
class _CommandPreviewCard extends StatelessWidget {
  final String command;
  final VoidCallback onCopy;

  const _CommandPreviewCard({required this.command, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF3A3318) : const Color(0xFFF6E58D),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.amber.shade700 : Colors.amber.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ZONE',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  letterSpacing: 1,
                  color: isDark ? Colors.amber.shade200 : Colors.brown.shade700,
                ),
              ),
              GestureDetector(
                onTap: onCopy,
                child: Icon(
                  Icons.copy_rounded,
                  size: 18,
                  color: isDark ? Colors.amber.shade200 : Colors.brown.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SelectableText(
            command,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 13,
              height: 1.4,
              color: isDark ? Colors.amber.shade100 : Colors.brown.shade800,
            ),
          ),
        ],
      ),
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
//
// import '../../../cubits/zone_lable/zone_label_cubit.dart';
// import '../../../db/db_model/settings_model/zone_master_model.dart';
//
// // ─────────────────────────────────────────────────────────────────────────────
// // CODE TABLES — from your spec
// // ─────────────────────────────────────────────────────────────────────────────
// class ZoneModeOption {
//   final String label;
//   final int code;
//   const ZoneModeOption(this.label, this.code);
// }
//
// class ZonePropertyCodes {
//   static const List<ZoneModeOption> zoneModes = [
//     ZoneModeOption('Disable Zone', 0),
//     ZoneModeOption('Instant zones', 1),
//     ZoneModeOption('Delayed zone', 2),
//     ZoneModeOption('Fire Zone', 3),
//     ZoneModeOption('Auto configure', 4),
//     ZoneModeOption('Tilt sensor', 5),
//     ZoneModeOption('Vibration sensor', 6),
//     ZoneModeOption('Tilt + vibration', 7),
//     ZoneModeOption('Switch mode', 8),
//     ZoneModeOption('Hooter', 9),
//   ];
//
//   static const List<ZoneModeOption> responseTimes = [
//     ZoneModeOption('50 ms', 0),
//     ZoneModeOption('100 ms', 1),
//     ZoneModeOption('250 ms', 2),
//     ZoneModeOption('500 ms', 3),
//     ZoneModeOption('750 ms', 4),
//   ];
//
//   static const List<ZoneModeOption> zoneTypes = [
//     ZoneModeOption('24 Hr', 0),
//     ZoneModeOption('Armed', 1),
//   ];
//
//   static const List<String> numberOfZones = ["8", "16", "24", "32", "40"];
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // PAGE
// // ─────────────────────────────────────────────────────────────────────────────
// class ZonePropertySettingPage extends StatefulWidget {
//   final int siteId;
//   const ZonePropertySettingPage({super.key, required this.siteId});
//
//   @override
//   State<ZonePropertySettingPage> createState() =>
//       _ZonePropertySettingPageState();
// }
//
// class _ZonePropertySettingPageState extends State<ZonePropertySettingPage> {
//   // Local selection state — keyed by zoneIndex (1-based)
//   // null = unset → represented as '*' in the command
//   final Map<int, int?> _wiredMode = {};
//   final Map<int, int?> _wiredResponseTime = {};
//   final Map<int, int?> _wiredType = {};
//
//   final Map<int, int?> _rfMode = {};
//   final Map<int, int?> _rfType = {};
//
//   @override
//   void initState() {
//     super.initState();
//     context.read<ZoneCubit>().loadZones(widget.siteId);
//   }
//
//   // ── Command builder ────────────────────────────────────────────────────
//   // Builds an N-char block: digit at zoneIndex position if set, else '*'
//   String _buildBlock(List<ZoneMasterModel> zones, Map<int, int?> selections) {
//     if (zones.isEmpty) return '';
//     final int maxIndex =
//     zones.map((z) => z.zoneIndex ?? 0).fold(0, (a, b) => a > b ? a : b);
//
//     final buffer = StringBuffer();
//     for (int i = 1; i <= maxIndex; i++) {
//       final value = selections[i];
//       buffer.write(value != null ? value.toString() : '*');
//     }
//     return buffer.toString();
//   }
//
//   String _buildFullCommand(List<ZoneMasterModel> zones) {
//     final wiredModeBlock = _buildBlock(zones, _wiredMode);
//     final rfModeBlock = _buildBlock(zones, _rfMode);
//     final wiredResponseBlock = _buildBlock(zones, _wiredResponseTime);
//     final wiredTypeBlock = _buildBlock(zones, _wiredType);
//     final rfTypeBlock = _buildBlock(zones, _rfType);
//
//     return [
//       wiredModeBlock,
//       rfModeBlock,
//       wiredResponseBlock,
//       wiredTypeBlock,
//       rfTypeBlock,
//     ].join(',');
//   }
//
//   void _copyCommand(String command) {
//     Clipboard.setData(ClipboardData(text: command));
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text('Command copied to clipboard'),
//         duration: Duration(seconds: 1),
//         behavior: SnackBarBehavior.floating,
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final scheme = theme.colorScheme;
//
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text(
//           'Zone Property Setting',
//           style: TextStyle(fontWeight: FontWeight.w600),
//         ),
//         centerTitle: true,
//       ),
//       body: Container(
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//             colors: [
//               scheme.primary.withOpacity(0.08),
//               scheme.secondary.withOpacity(0.08),
//             ],
//           ),
//         ),
//         child: BlocBuilder<ZoneCubit, ZoneState>(
//           builder: (context, state) {
//             if (state is ZoneLoading) {
//               return const Center(child: CircularProgressIndicator());
//             }
//
//             if (state is! ZoneLoaded) {
//               return const SizedBox();
//             }
//
//             // ── SORTED ZONES ──────────────────────────────────────────
//             final zones = List<ZoneMasterModel>.from(state.zones)
//               ..sort(
//                       (a, b) => (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));
//
//             // ── ACTIVE ZONES ONLY ─────────────────────────────────────
//             final activeZones =
//             zones.where((z) => (z.isActive ?? false)).toList();
//
//             if (activeZones.isEmpty) {
//               return Center(
//                 child: Column(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Icon(Icons.sensors_off_rounded,
//                         size: 64, color: theme.disabledColor),
//                     const SizedBox(height: 16),
//                     Text(
//                       'No active zones found',
//                       style: theme.textTheme.titleMedium
//                           ?.copyWith(color: theme.disabledColor),
//                     ),
//                   ],
//                 ),
//               );
//             }
//
//             final commandPreview = _buildFullCommand(activeZones);
//
//             return ListView(
//               padding: const EdgeInsets.all(12),
//               children: [
//                 _HeaderCard(zoneCount: activeZones.length),
//                 const SizedBox(height: 20),
//
//                 // ── SECTION 1: WIRED ZONES ─────────────────────────────
//                 _SectionLabel(
//                   icon: Icons.cable_rounded,
//                   title: 'Wired Zones',
//                   count: activeZones.length,
//                   color: scheme.primary,
//                 ),
//                 const SizedBox(height: 12),
//                 ...activeZones.map((zone) {
//                   final idx = zone.zoneIndex ?? 0;
//                   return _ZoneRow(
//                     zone: zone,
//                     accent: scheme.primary,
//                     showResponseTime: true,
//                     selectedMode: _wiredMode[idx],
//                     selectedResponseTime: _wiredResponseTime[idx],
//                     selectedType: _wiredType[idx],
//                     onModeChanged: (v) =>
//                         setState(() => _wiredMode[idx] = v),
//                     onResponseTimeChanged: (v) =>
//                         setState(() => _wiredResponseTime[idx] = v),
//                     onTypeChanged: (v) =>
//                         setState(() => _wiredType[idx] = v),
//                   );
//                 }),
//
//                 const SizedBox(height: 28),
//
//                 // ── SECTION 2: RF ZONES ────────────────────────────────
//                 _SectionLabel(
//                   icon: Icons.wifi_tethering_rounded,
//                   title: 'RF Zones',
//                   count: activeZones.length,
//                   color: Colors.teal,
//                 ),
//                 const SizedBox(height: 12),
//                 ...activeZones.map((zone) {
//                   final idx = zone.zoneIndex ?? 0;
//                   return _ZoneRow(
//                     zone: zone,
//                     accent: Colors.teal,
//                     showResponseTime: false,
//                     selectedMode: _rfMode[idx],
//                     selectedResponseTime: null,
//                     selectedType: _rfType[idx],
//                     onModeChanged: (v) => setState(() => _rfMode[idx] = v),
//                     onResponseTimeChanged: null,
//                     onTypeChanged: (v) => setState(() => _rfType[idx] = v),
//                   );
//                 }),
//
//                 const SizedBox(height: 28),
//
//                 // ── LIVE COMMAND PREVIEW ───────────────────────────────
//                 _CommandPreviewCard(
//                   command: commandPreview,
//                   onCopy: () => _copyCommand(commandPreview),
//                 ),
//
//                 const SizedBox(height: 24),
//
//                 // ── SUBMIT BUTTON ───────────────────────────────────────
//                 SizedBox(
//                   height: 56,
//                   child: ElevatedButton(
//                     onPressed: () => _copyCommand(commandPreview),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: scheme.primary,
//                       foregroundColor: scheme.onPrimary,
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(16),
//                       ),
//                       elevation: 2,
//                       shadowColor: scheme.primary.withOpacity(0.3),
//                     ),
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         const Icon(Icons.send_rounded),
//                         const SizedBox(width: 10),
//                         const Text(
//                           'Send Zone Command',
//                           style: TextStyle(
//                               fontSize: 16, fontWeight: FontWeight.w600),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 20),
//               ],
//             );
//           },
//         ),
//       ),
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // HEADER CARD
// // ─────────────────────────────────────────────────────────────────────────────
// class _HeaderCard extends StatelessWidget {
//   final int zoneCount;
//   const _HeaderCard({required this.zoneCount});
//
//   @override
//   Widget build(BuildContext context) {
//     final scheme = Theme.of(context).colorScheme;
//
//     return Card(
//       elevation: 0,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//       color: scheme.surface.withOpacity(0.9),
//       child: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Row(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: scheme.primary.withOpacity(0.12),
//                 shape: BoxShape.circle,
//               ),
//               child: Icon(Icons.settings_input_antenna_rounded,
//                   color: scheme.primary, size: 28),
//             ),
//             const SizedBox(width: 16),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     'Configure Zone Properties',
//                     style: TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                       color: scheme.onSurface,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     '$zoneCount active zone${zoneCount == 1 ? '' : 's'} loaded',
//                     style: TextStyle(
//                       fontSize: 14,
//                       color: scheme.onSurface.withOpacity(0.6),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // SECTION LABEL
// // ─────────────────────────────────────────────────────────────────────────────
// class _SectionLabel extends StatelessWidget {
//   final IconData icon;
//   final String title;
//   final int count;
//   final Color color;
//
//   const _SectionLabel({
//     required this.icon,
//     required this.title,
//     required this.count,
//     required this.color,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final scheme = Theme.of(context).colorScheme;
//
//     return Row(
//       children: [
//         Container(
//           padding: const EdgeInsets.all(8),
//           decoration: BoxDecoration(
//             color: color.withOpacity(0.12),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(icon, color: color, size: 18),
//         ),
//         const SizedBox(width: 10),
//         Text(
//           title,
//           style: TextStyle(
//             fontSize: 16,
//             fontWeight: FontWeight.w700,
//             color: scheme.onSurface,
//           ),
//         ),
//         const SizedBox(width: 8),
//         Container(
//           padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
//           decoration: BoxDecoration(
//             color: color.withOpacity(0.12),
//             borderRadius: BorderRadius.circular(20),
//           ),
//           child: Text(
//             '$count',
//             style: TextStyle(
//                 fontSize: 12, fontWeight: FontWeight.bold, color: color),
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // ZONE ROW — one card per zone, with mode / type / (response time) dropdowns
// // ─────────────────────────────────────────────────────────────────────────────
// class _ZoneRow extends StatelessWidget {
//   final ZoneMasterModel zone;
//   final Color accent;
//   final bool showResponseTime;
//
//   final int? selectedMode;
//   final int? selectedResponseTime;
//   final int? selectedType;
//
//   final ValueChanged<int?>? onModeChanged;
//   final ValueChanged<int?>? onResponseTimeChanged;
//   final ValueChanged<int?>? onTypeChanged;
//
//   const _ZoneRow({
//     required this.zone,
//     required this.accent,
//     required this.showResponseTime,
//     required this.selectedMode,
//     required this.selectedResponseTime,
//     required this.selectedType,
//     required this.onModeChanged,
//     required this.onResponseTimeChanged,
//     required this.onTypeChanged,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final scheme = Theme.of(context).colorScheme;
//     final displayName =
//     (zone.zoneLabel?.isNotEmpty ?? false) ? zone.zoneLabel! : (zone.zoneName ?? 'Zone ${zone.zoneIndex}');
//
//     return Card(
//       elevation: 1,
//       margin: const EdgeInsets.only(bottom: 12),
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//         side: BorderSide(color: scheme.outlineVariant, width: 1),
//       ),
//       child: Padding(
//         padding: const EdgeInsets.all(14),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // ── Zone identity badge ────────────────────────────────
//             Row(
//               children: [
//                 Container(
//                   width: 32,
//                   height: 32,
//                   alignment: Alignment.center,
//                   decoration: BoxDecoration(
//                     color: accent.withOpacity(0.12),
//                     shape: BoxShape.circle,
//                     border: Border.all(color: accent.withOpacity(0.3)),
//                   ),
//                   child: Text(
//                     '${zone.zoneIndex}',
//                     style: TextStyle(
//                         fontWeight: FontWeight.bold, color: accent),
//                   ),
//                 ),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: Text(
//                     displayName,
//                     overflow: TextOverflow.ellipsis,
//                     style: TextStyle(
//                       fontWeight: FontWeight.w600,
//                       color: scheme.onSurface,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 12),
//
//             // ── Dropdown row: Mode | (Response time) | Type ─────────
//             Row(
//               children: [
//                 Expanded(
//                   child: _CodeDropdown(
//                     label: 'Mode',
//                     accent: accent,
//                     options: ZonePropertyCodes.zoneModes,
//                     value: selectedMode,
//                     onChanged: onModeChanged,
//                   ),
//                 ),
//                 if (showResponseTime) ...[
//                   const SizedBox(width: 8),
//                   Expanded(
//                     child: _CodeDropdown(
//                       label: 'Resp. Time',
//                       accent: accent,
//                       options: ZonePropertyCodes.responseTimes,
//                       value: selectedResponseTime,
//                       onChanged: onResponseTimeChanged,
//                     ),
//                   ),
//                 ],
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: _CodeDropdown(
//                     label: 'Type',
//                     accent: accent,
//                     options: ZonePropertyCodes.zoneTypes,
//                     value: selectedType,
//                     onChanged: onTypeChanged,
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // CODE DROPDOWN — generic dropdown bound to a (label, code) option list
// // ─────────────────────────────────────────────────────────────────────────────
// class _CodeDropdown extends StatelessWidget {
//   final String label;
//   final Color accent;
//   final List<ZoneModeOption> options;
//   final int? value;
//   final ValueChanged<int?>? onChanged;
//
//   const _CodeDropdown({
//     required this.label,
//     required this.accent,
//     required this.options,
//     required this.value,
//     required this.onChanged,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final scheme = Theme.of(context).colorScheme;
//
//     return DropdownButtonFormField<int>(
//       value: value,
//       isExpanded: true,
//       decoration: InputDecoration(
//         labelText: label,
//         labelStyle: const TextStyle(fontSize: 11),
//         isDense: true,
//         contentPadding:
//         const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(10),
//           borderSide: BorderSide(color: accent, width: 2),
//         ),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(10),
//         ),
//         border: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(10),
//         ),
//       ),
//       icon: Icon(Icons.arrow_drop_down_rounded, color: accent, size: 18),
//       dropdownColor: scheme.surface,
//       borderRadius: BorderRadius.circular(10),
//       style: TextStyle(fontSize: 12, color: scheme.onSurface),
//       hint: const Text('—', style: TextStyle(fontSize: 12)),
//       items: options.map((opt) {
//         return DropdownMenuItem<int>(
//           value: opt.code,
//           child: Text(
//             opt.label,
//             overflow: TextOverflow.ellipsis,
//             style: const TextStyle(fontSize: 12),
//           ),
//         );
//       }).toList(),
//       onChanged: onChanged,
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // COMMAND PREVIEW CARD — yellow box matching the reference image
// // ─────────────────────────────────────────────────────────────────────────────
// class _CommandPreviewCard extends StatelessWidget {
//   final String command;
//   final VoidCallback onCopy;
//
//   const _CommandPreviewCard({required this.command, required this.onCopy});
//
//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF3A3318) : const Color(0xFFF6E58D),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(
//           color: isDark ? Colors.amber.shade700 : Colors.amber.shade300,
//         ),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(
//                 'ZONE',
//                 style: TextStyle(
//                   fontWeight: FontWeight.bold,
//                   fontSize: 13,
//                   letterSpacing: 1,
//                   color: isDark ? Colors.amber.shade200 : Colors.brown.shade700,
//                 ),
//               ),
//               GestureDetector(
//                 onTap: onCopy,
//                 child: Icon(
//                   Icons.copy_rounded,
//                   size: 18,
//                   color: isDark ? Colors.amber.shade200 : Colors.brown.shade700,
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 6),
//           SelectableText(
//             command,
//             style: TextStyle(
//               fontFamily: 'monospace',
//               fontSize: 13,
//               height: 1.4,
//               color: isDark ? Colors.amber.shade100 : Colors.brown.shade800,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
