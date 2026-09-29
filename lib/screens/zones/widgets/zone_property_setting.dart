
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/data/models/settings_model/zone_property_config_model.dart';
import 'package:di_cqur/screens/site_settings/widgets/appbar_with_subtitle.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';
import 'package:di_cqur/screens/zones/repositories/zone_property_config_repo.dart';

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

  ZonePropertyConfigModel _configFor(int zoneIndex) {
    return _configs[zoneIndex] ??
        ZonePropertyConfigModel(siteId: widget.siteId, zoneIndex: zoneIndex);
  }

  void _updateConfig(int zoneIndex, ZonePropertyConfigModel updated) {
    setState(() => _configs[zoneIndex] = updated);
  }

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

  Future<void> _saveAllConfigs(String commandPreview) async {
    try {
      sl<PanelCommandService>().zonePropertyUpdate(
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
        centerTitle: true,
      ),
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                scheme.primary.commonOpacity(0.08),
                scheme.secondary.commonOpacity(0.08),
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
                context.read<ZoneCubit>().loadZones(widget.siteId);
                return const Center(child: CircularProgressIndicator());
              }

              final zones = List<ZoneMasterModel>.from(
                state.zones,
              )..sort((a, b) => (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));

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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: _HeaderCard(zoneCount: activeZones.length),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: TabBar(
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        splashFactory: NoSplash.splashFactory,
                        indicator: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: scheme.primary.commonOpacity(0.2),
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
            },
          ),
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final int zoneCount;

  const _HeaderCard({required this.zoneCount});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: scheme.surface.commonOpacity(0.9),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.primary.commonOpacity(0.12),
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
                      color: scheme.onSurface.commonOpacity(0.6),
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
          color: scheme.outlineVariant.commonOpacity(0.5),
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
            color: accent.commonOpacity(0.12),
            shape: BoxShape.circle,
            border: Border.all(color: accent.commonOpacity(0.35)),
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
    );
  }
}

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
      initialValue: value,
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
