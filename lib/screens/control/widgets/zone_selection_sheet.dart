import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/screens/zones/repositories/zone_label_repo.dart';

Future<String?> showZoneSelectionSheet({
  required BuildContext context,
  required SiteMasterModel site,
}) async {
  return await CustomBottomSheet.show<String>(
    context: context,
    child: ZoneSelectionContent(site: site),
  );
}

class ZoneSelectionContent extends StatefulWidget {
  final SiteMasterModel site;

  const ZoneSelectionContent({super.key, required this.site});

  @override
  State<ZoneSelectionContent> createState() => _ZoneSelectionContentState();
}

class _ZoneSelectionContentState extends State<ZoneSelectionContent> {
  final TextEditingController _searchController = TextEditingController();
  List<ZoneMasterModel> _dbZones = [];
  List<_ZoneDisplayItem> _allZones = [];
  List<_ZoneDisplayItem> _filteredZones = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadZones();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadZones() async {
    try {
      final siteId = widget.site.id;
      if (siteId != null) {
        final zones = await ZoneService().getAllZonesBySiteId(siteId);
        if (mounted && zones.isNotEmpty) {
          _dbZones = zones;
        }
      }
    } catch (e) {
      debugPrint("Error loading zones for selection: $e");
    }
    _prepareDisplayItems();
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _prepareDisplayItems() {
    final bool isFire =
        widget.site.panelType.toLowerCase().contains('fire') ||
        AppSingleton.isFireGuard;
    final parsed = int.tryParse(widget.site.numberOfZone);

    int count = 0;
    if (_dbZones.isNotEmpty) {
      count = _dbZones.length;
    } else if (parsed != null && parsed > 0) {
      count = parsed;
    } else if (!isFire) {
      count = 8;
    }

    if (count == 0) {
      _allZones = [];
      _filteredZones = [];
      return;
    }

    final List<_ZoneDisplayItem> list = [];

    for (int i = 0; i < count; i++) {
      final zoneNum = i + 1;
      ZoneMasterModel? dbZone;
      if (i < _dbZones.length) {
        dbZone = _dbZones[i];
      }

      String label = 'Zone $zoneNum';
      if (dbZone != null) {
        if (dbZone.zoneLabel != null && dbZone.zoneLabel!.trim().isNotEmpty) {
          label = dbZone.zoneLabel!.trim();
        } else if (dbZone.zoneName != null &&
            dbZone.zoneName!.trim().isNotEmpty) {
          label = dbZone.zoneName!.trim();
        }
      }

      list.add(
        _ZoneDisplayItem(zoneNumber: zoneNum, label: label, zoneMaster: dbZone),
      );
    }

    _allZones = list;
    _filteredZones = List.from(list);
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredZones = List.from(_allZones);
      } else {
        _filteredZones = _allZones.where((item) {
          return item.label.toLowerCase().contains(query) ||
              item.zoneNumber.toString().contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Colors.redAccent, Colors.orangeAccent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.redAccent.commonOpacity(0.30),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.local_fire_department_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            12.horizontalSpace,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Select Target Zone',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: colors.onSurface,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer.commonOpacity(0.4),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_allZones.length} Zones',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: colors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  2.verticalSpace,
                  Text(
                    'Trigger Emergency Fire Alert',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.redAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        14.verticalSpace,
        if (_isLoading)
          _buildLoadingSkeleton(colors)
        else if (_filteredZones.isEmpty)
          _buildEmptyState(colors)
        else
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.45,
            ),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.5,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: _filteredZones.length,
              itemBuilder: (context, index) {
                final item = _filteredZones[index];
                return _HoldToFireZoneButton(
                  item: item,
                  colors: colors,
                  dark: dark,
                  onFireTriggered: (zoneStr) {
                    Navigator.pop(context, zoneStr);
                  },
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildLoadingSkeleton(ColorScheme colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 2.5,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: 6,
        itemBuilder: (context, index) {
          return Container(
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.commonOpacity(0.25),
              borderRadius: BorderRadius.circular(16),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colors) {
    final search = _searchController.text.trim();
    if (search.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.search_off_rounded,
                size: 32,
                color: colors.onSurfaceVariant.commonOpacity(0.4),
              ),
              8.verticalSpace,
              Text(
                'No zones match "$search"',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.sensors_off_rounded,
              size: 40,
              color: Colors.amber.shade800.commonOpacity(0.70),
            ),
            10.verticalSpace,
            Text(
              'No Fire Guard Zone Status Received',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
              ),
            ),
            4.verticalSpace,
            Text(
              'Zone list will automatically appear as soon as health status is received from ${widget.site.siteName}.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: colors.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HoldToFireZoneButton extends StatefulWidget {
  final _ZoneDisplayItem item;
  final ColorScheme colors;
  final bool dark;
  final ValueChanged<String> onFireTriggered;

  const _HoldToFireZoneButton({
    required this.item,
    required this.colors,
    required this.dark,
    required this.onFireTriggered,
  });

  @override
  State<_HoldToFireZoneButton> createState() => _HoldToFireZoneButtonState();
}

class _HoldToFireZoneButtonState extends State<_HoldToFireZoneButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _holdController;
  bool _isHolding = false;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    _holdController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        HapticFeedback.vibrate();
        widget.onFireTriggered(widget.item.zoneNumber.toString());
      }
    });
  }

  @override
  void dispose() {
    _holdController.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_isHolding) return;
    setState(() => _isHolding = true);
    HapticFeedback.selectionClick();
    _holdController.forward(from: 0.0);
  }

  void _onPointerUp(PointerUpEvent event) {
    _cancelHold();
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _cancelHold();
  }

  void _cancelHold() {
    if (_isHolding) {
      setState(() => _isHolding = false);
      if (_holdController.status != AnimationStatus.completed) {
        _holdController.reverse();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final zoneStr = widget.item.zoneNumber.toString();
    final paddedNum = widget.item.zoneNumber < 10
        ? '0${widget.item.zoneNumber}'
        : '${widget.item.zoneNumber}';

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: AnimatedBuilder(
        animation: _holdController,
        builder: (context, child) {
          final progress = _holdController.value;

          return Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color.lerp(
                    widget.colors.surfaceContainerHighest.commonOpacity(0.35),
                    Colors.red.shade900,
                    progress,
                  )!,
                  Color.lerp(
                    widget.colors.surface,
                    Colors.redAccent.shade700,
                    progress,
                  )!,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Color.lerp(
                  widget.colors.outlineVariant.commonOpacity(0.40),
                  Colors.redAccent,
                  progress,
                )!,
                width: 1.5 + (progress * 1.5),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.redAccent.commonOpacity(
                    0.15 + (progress * 0.35),
                  ),
                  blurRadius: 6 + (progress * 12),
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Animated Progress Fill Background
                FractionallySizedBox(
                  widthFactor: progress,
                  heightFactor: 1.0,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.redAccent.commonOpacity(0.85),
                          Colors.deepOrangeAccent.commonOpacity(0.95),
                        ],
                      ),
                    ),
                  ),
                ),

                // Button Content
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _isHolding
                              ? Colors.white.commonOpacity(0.25)
                              : Colors.redAccent.commonOpacity(0.15),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _isHolding
                                ? Colors.white.commonOpacity(0.50)
                                : Colors.redAccent.commonOpacity(0.30),
                          ),
                        ),
                        child: Text(
                          paddedNum,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                            color: _isHolding ? Colors.white : Colors.redAccent,
                          ),
                        ),
                      ),
                      10.horizontalSpace,
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: _isHolding
                                    ? Colors.white
                                    : widget.colors.onSurface,
                              ),
                            ),
                            2.verticalSpace,
                            Text(
                              _isHolding
                                  ? (progress >= 0.99
                                        ? 'FIRING!'
                                        : 'HOLD 3s (${(3 - (progress * 3)).toStringAsFixed(1)}s)')
                                  : 'Zone $zoneStr • Hold 3s',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: _isHolding
                                    ? Colors.amber.shade200
                                    : widget.colors.onSurfaceVariant
                                          .commonOpacity(0.70),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 20,
                        color: _isHolding
                            ? Colors.amber.shade300
                            : Colors.redAccent.commonOpacity(0.50),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ZoneDisplayItem {
  final int zoneNumber;
  final String label;
  final ZoneMasterModel? zoneMaster;

  _ZoneDisplayItem({
    required this.zoneNumber,
    required this.label,
    this.zoneMaster,
  });
}
