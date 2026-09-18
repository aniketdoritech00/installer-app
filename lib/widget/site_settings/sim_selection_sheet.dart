import 'package:di_cqur/cubits/sim_detail/sim_detail_cubit.dart';
import 'package:di_cqur/model/sim_info_model.dart';
import 'package:di_cqur/repository/sim_details_repo.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/splash.dart';
import '../../db/db_model/sim_detail_model.dart';

bool _isSimSheetOpen = false;

Future<void> openSimSheet(
  BuildContext context,
  List<SimInfoModel> simData, {
  SimDetailModel? savedSim,
  bool isInitial = false,
}) async {
  if (simData.isEmpty || _isSimSheetOpen) {
    if (simData.isEmpty) {
      context.showError('No SIM cards found');
    }
    return;
  }

  _isSimSheetOpen = true;

  await showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    showDragHandle: true,
    enableDrag: !isInitial,
    isDismissible: !isInitial,
    builder: (context) {
      return SimSelectionContent(
        simData: simData,
        savedSim: savedSim,
        isInitial: isInitial,
      );
    },
  );

  _isSimSheetOpen = false;
}

class SimSelectionContent extends StatefulWidget {
  final List<SimInfoModel> simData;
  final SimDetailModel? savedSim;
  final bool isInitial;

  const SimSelectionContent({
    super.key,
    required this.simData,
    this.savedSim,
    required this.isInitial,
  });

  @override
  State<SimSelectionContent> createState() => _SimSelectionContentState();
}

class _SimSelectionContentState extends State<SimSelectionContent>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return PopScope(
      canPop: !widget.isInitial,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          boxShadow: [
            BoxShadow(
              color: colors.surface.withValues(alpha: 0.2),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _AnimatedHeaderIcon(),
                16.verticalSpace,
                Text(
                  "Choose SIM Card",
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                  ),
                ),
                8.verticalSpace,
                Text(
                  "Select the SIM that will be used for SMS communication.",
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                ),
                24.verticalSpace,
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: widget.simData.length,
                    separatorBuilder: (_, __) => 12.verticalSpace,
                    itemBuilder: (context, index) {
                      final sim = widget.simData[index];
                      final isSelected =
                          widget.savedSim?.subscriptionId == sim.subId;

                      // Staggered animation
                      final animation = CurvedAnimation(
                        parent: _controller,
                        curve: Interval(
                          (index / widget.simData.length) * 0.5,
                          1.0,
                          curve: Curves.easeOutQuart,
                        ),
                      );

                      return SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.2, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: FadeTransition(
                          opacity: animation,
                          child: _buildSimTile(
                            context,
                            sim,
                            isSelected,
                            theme,
                            colors,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (widget.isInitial) 16.verticalSpace,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSimTile(
    BuildContext context,
    SimInfoModel sim,
    bool selected,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: selected
            ? LinearGradient(
                colors: [colors.primary, colors.primary.withValues(alpha: 0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: selected ? null : colors.surfaceContainerLow,
        border: Border.all(
          color: selected
              ? colors.primary
              : colors.outlineVariant.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          if (selected)
            BoxShadow(
              color: colors.primary.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () async {
            HapticFeedback.mediumImpact();
            if (widget.isInitial) {
              await SimDetailRepository().confirmSim(context, sim);
              if (context.mounted) {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const SplashScreen()),
                );
              }
              return;
            }

            final model = SimDetailModel(
              id: widget.savedSim?.id,
              userId: 1,
              carrier: sim.carrierName,
              subscriptionId: sim.subId,
              number: sim.phoneNumber,
              slot: sim.slotIndex,
            );

            final cubit = context.read<SimDetailCubit>();
            if (widget.savedSim == null) {
              cubit.addSim(model);
            } else {
              cubit.updateSim(model);
            }
            AppPreferences.setSelectedSim(sim.subId);
            Navigator.pop(context);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.2)
                        : colors.primaryContainer.withValues(alpha: 0.4),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.sim_card_rounded,
                    color: selected ? Colors.white : colors.primary,
                    size: 26,
                  ),
                ),
                20.horizontalSpace,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              sim.carrierName.isEmpty
                                  ? "Unknown Carrier"
                                  : sim.carrierName,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? Colors.white
                                    : colors.onSurface,
                              ),
                            ),
                          ),
                          if (selected) ...[
                            8.horizontalSpace,
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                "ACTIVE",
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      4.verticalSpace,
                      Text(
                        "Slot ${sim.slotIndex + 1}${sim.phoneNumber.isNotEmpty ? ' • ${sim.phoneNumber}' : ''}",
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: selected
                              ? Colors.white.withValues(alpha: 0.7)
                              : colors.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                12.horizontalSpace,
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? Colors.white
                          : colors.outlineVariant.withValues(alpha: 0.5),
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.check,
                    color: selected ? colors.primary : Colors.transparent,
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedHeaderIcon extends StatefulWidget {
  const _AnimatedHeaderIcon();

  @override
  State<_AnimatedHeaderIcon> createState() => _AnimatedHeaderIconState();
}

class _AnimatedHeaderIconState extends State<_AnimatedHeaderIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      alignment: Alignment.center,
      children: [
        ScaleTransition(
          scale: _pulseAnimation,
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: colors.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.sim_card_rounded,
            size: 28,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
