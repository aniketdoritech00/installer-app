import 'dart:math' as math;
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

    var count = parsed ?? 0;
    for (final zone in _dbZones) {
      final zoneIndex = zone.zoneIndex ?? 0;
      if (zoneIndex > count) count = zoneIndex;
    }
    if (count == 0 && !isFire) {
      count = 8;
    }

    if (count == 0) {
      _allZones = [];
      _filteredZones = [];
      return;
    }

    final List<_ZoneDisplayItem> list = [];
    final zonesByIndex = {
      for (final zone in _dbZones)
        if (zone.zoneIndex != null) zone.zoneIndex!: zone,
    };

    for (int i = 0; i < count; i++) {
      final zoneNum = i + 1;
      final dbZone = zonesByIndex[zoneNum];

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
            CommonContainer(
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
                      CommonContainer(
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
                childAspectRatio: 2.15,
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
          childAspectRatio: 2.15,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: 6,
        itemBuilder: (context, index) {
          return CommonContainer(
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
    with TickerProviderStateMixin {
  /// Global shared notifier ensuring only ONE zone can be held at any time
  static final ValueNotifier<Object?> activeZoneNotifier =
      ValueNotifier<Object?>(null);

  bool get _isAnotherZoneActive =>
      activeZoneNotifier.value != null && activeZoneNotifier.value != this;

  // 1. Hold Controller (3 seconds)
  late final AnimationController _holdController;

  // 2. Ambient Idle Pulse
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;
  late final Animation<double> _pulseOpacity;

  Timer? _holdTimer;
  bool _isHolding = false;
  Offset? _startPosition;
  int? _activePointerId;
  int _lastHapticTick = 0;

  static const Duration _holdDuration = Duration(seconds: 3);
  static const double _movementTolerance = 25.0;

  @override
  void initState() {
    super.initState();

    activeZoneNotifier.addListener(_onActiveZoneChanged);

    // Hold controller
    _holdController = AnimationController(vsync: this, duration: _holdDuration)
      ..addListener(_onHoldProgressChanged);

    // Ambient Idle Pulse
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _pulseScale = Tween<double>(begin: 1.0, end: 1.28).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOutQuad),
    );

    _pulseOpacity = Tween<double>(begin: 0.35, end: 0.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOutQuad),
    );
  }

  void _onActiveZoneChanged() {
    if (mounted) setState(() {});
  }

  void _onHoldProgressChanged() {
    if (!_isHolding) return;
    final progress = _holdController.value;

    final tick = (progress * 3).floor();
    if (tick > _lastHapticTick && tick > 0 && tick < 3) {
      _lastHapticTick = tick;
      if (tick == 1) {
        HapticFeedback.lightImpact();
      } else if (tick == 2) {
        HapticFeedback.mediumImpact();
      }
    }
  }

  @override
  void dispose() {
    activeZoneNotifier.removeListener(_onActiveZoneChanged);
    if (activeZoneNotifier.value == this) {
      activeZoneNotifier.value = null;
    }
    _holdTimer?.cancel();
    _holdController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _startHold(PointerDownEvent event, bool isDisabled) {
    if (isDisabled ||
        _isHolding ||
        _isAnotherZoneActive ||
        _activePointerId != null) {
      return;
    }

    _activePointerId = event.pointer;
    activeZoneNotifier.value = this;
    _startPosition = event.position;
    _lastHapticTick = 0;
    _holdTimer?.cancel();

    HapticFeedback.mediumImpact();

    setState(() {
      _isHolding = true;
    });

    _holdController
      ..stop()
      ..forward();

    final remainingDuration = Duration(
      milliseconds: (_holdDuration.inMilliseconds * (1 - _holdController.value))
          .ceil(),
    );
    _holdTimer = Timer(remainingDuration, () {
      if (!mounted) return;
      if (_isHolding) {
        _completeAction();
      }
    });
  }

  void _handleMove(PointerMoveEvent event) {
    if (event.pointer != _activePointerId) return;
    if (!_isHolding || _startPosition == null) return;

    final distance = (event.position - _startPosition!).distance;
    if (distance > _movementTolerance) {
      _cancelHold();
    }
  }

  void _handleRelease(PointerEvent event) {
    if (event.pointer != _activePointerId) return;
    _activePointerId = null;
    if (!_isHolding) return;
    _cancelHold();
  }

  void _cancelHold() {
    _activePointerId = null;
    if (!_isHolding) return;

    if (activeZoneNotifier.value == this) {
      activeZoneNotifier.value = null;
    }

    _holdTimer?.cancel();
    _holdTimer = null;
    _startPosition = null;

    _holdController
      ..stop()
      ..reverse();

    if (!mounted) return;

    setState(() {
      _isHolding = false;
    });

    HapticFeedback.selectionClick();
  }

  void _completeAction() {
    if (!mounted) return;

    _activePointerId = null;
    _holdTimer?.cancel();
    _holdTimer = null;
    _startPosition = null;

    _holdController
      ..stop()
      ..value = 1.0;

    HapticFeedback.heavyImpact();

    if (activeZoneNotifier.value == this) {
      activeZoneNotifier.value = null;
    }

    widget.onFireTriggered(widget.item.zoneNumber.toString());
  }

  String _subtitle(double progress) {
    if (_isHolding) {
      final remainingMs =
          _holdDuration.inMilliseconds -
          (progress * _holdDuration.inMilliseconds);
      final remainingSec = (remainingMs / 1000).clamp(0.1, 3.0);
      return progress >= 0.99
          ? 'FIRING!'
          : 'Hold ${remainingSec.toStringAsFixed(1)}s • ${(progress * 100).toInt()}%';
    }
    if (progress > 0) {
      return 'Progress fading • ${(progress * 100).toInt()}%';
    }
    final zoneStr = widget.item.zoneNumber.toString();
    return 'Zone $zoneStr • Hold 3s';
  }

  @override
  Widget build(BuildContext context) {
    final bool isAnotherZoneActive = _isAnotherZoneActive;
    final bool isDisabled = isAnotherZoneActive;
    final paddedNum = widget.item.zoneNumber < 10
        ? '0${widget.item.zoneNumber}'
        : '${widget.item.zoneNumber}';

    const Color accentColor = Colors.redAccent;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _holdController,
        _pulseController,
        activeZoneNotifier,
      ]),
      builder: (context, child) {
        final progress = _holdController.value;

        final hasHoldProgress = progress > 0;
        final borderColor = hasHoldProgress
            ? Color.lerp(accentColor.commonOpacity(0.4), accentColor, progress)!
            : widget.colors.outlineVariant.commonOpacity(0.35);

        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) => _startHold(event, isDisabled),
          onPointerMove: (event) => _handleMove(event),
          onPointerUp: (event) => _handleRelease(event),
          onPointerCancel: (event) => _handleRelease(event),
          child: AnimatedScale(
            scale: _isHolding ? 0.95 : 1.0,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            child: Opacity(
              opacity: isDisabled ? 0.38 : 1.0,
              child: CommonContainer(
                decoration: BoxDecoration(
                  color: widget.dark
                      ? widget.colors.surface
                      : widget.colors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: borderColor,
                    width: _isHolding ? 1.6 : 1.1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.commonOpacity(
                        _isHolding ? 0.28 : 0.04,
                      ),
                      blurRadius: _isHolding ? 18 : 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Stack(
                    children: [
                      // 1. Animated Horizontal Progress Fill Background
                      if (hasHoldProgress)
                        Positioned.fill(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: progress.clamp(0.0, 1.0),
                              heightFactor: 1.0,
                              child: CommonContainer(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      accentColor.commonOpacity(0.30),
                                      accentColor.commonOpacity(0.12),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                      // 2. Radial Glow when holding
                      if (hasHoldProgress)
                        Positioned.fill(
                          child: Opacity(
                            opacity: (progress * 0.75).clamp(0.0, 0.75),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: Alignment.centerLeft,
                                  radius: 1.1,
                                  colors: [
                                    accentColor.commonOpacity(0.25),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                      // 3. Glowing Bottom Accent Progress Bar
                      if (hasHoldProgress)
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: progress.clamp(0.0, 1.0),
                              child: CommonContainer(
                                height: 3.5,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Colors.orangeAccent, accentColor],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: accentColor.commonOpacity(0.85),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                      // 4. Main Card Content
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            // Circular Animated Ring Badge
                            _buildAnimatedBadge(
                              progress: progress,
                              paddedNum: paddedNum,
                              color: accentColor,
                            ),

                            10.horizontalSpace,

                            // Zone Info & Animated Countdown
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
                                      letterSpacing: 0.1,
                                      color: _isHolding
                                          ? accentColor
                                          : widget.colors.onSurface,
                                    ),
                                  ),
                                  2.verticalSpace,
                                  Text(
                                    _subtitle(progress),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.1,
                                      color: _isHolding
                                          ? accentColor.commonOpacity(0.95)
                                          : widget.colors.onSurfaceVariant
                                                .commonOpacity(0.72),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Flame Icon with Dynamic Scale
                            Transform.scale(
                              scale: _isHolding ? (1.1 + progress * 0.15) : 1.0,
                              child: Icon(
                                Icons.local_fire_department_rounded,
                                size: 21,
                                color: _isHolding
                                    ? Colors.amber.shade300
                                    : accentColor.commonOpacity(0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAnimatedBadge({
    required double progress,
    required String paddedNum,
    required Color color,
  }) {
    final double badgeScale = _isHolding ? (1.0 + progress * 0.12) : 1.0;

    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ambient Pulse Ring when idle
          if (!_isHolding)
            ScaleTransition(
              scale: _pulseScale,
              child: CommonContainer(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.commonOpacity(_pulseOpacity.value),
                    width: 1.4,
                  ),
                ),
              ),
            ),

          // Custom Circular Progress Ring
          CustomPaint(
            size: const Size(44, 44),
            painter: _ZoneRingProgressPainter(
              progress: progress,
              color: color,
              trackColor: color.commonOpacity(0.12),
              isHolding: _isHolding,
            ),
          ),

          // Inner Circle with Number
          Transform.scale(
            scale: badgeScale,
            child: CommonContainer(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.commonOpacity(_isHolding ? 0.24 : 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.commonOpacity(_isHolding ? 0.45 : 0.25),
                  width: 1.0,
                ),
                boxShadow: _isHolding
                    ? [
                        BoxShadow(
                          color: color.commonOpacity(0.35),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: Text(
                paddedNum,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  color: _isHolding ? color : color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneRingProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;
  final bool isHolding;

  _ZoneRingProgressPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.isHolding,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 3.0) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.0) {
      final sweepAngle = 2 * math.pi * progress;

      if (isHolding) {
        final glowPaint = Paint()
          ..color = color.commonOpacity(0.35)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 4.8
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);

        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          -math.pi / 2,
          sweepAngle,
          false,
          glowPaint,
        );
      }

      final progressPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.8;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ZoneRingProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.isHolding != isHolding;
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
