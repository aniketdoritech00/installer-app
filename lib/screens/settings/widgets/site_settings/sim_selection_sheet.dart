import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/sim_detail_model.dart';
import 'package:di_cqur/data/models/sim_info_model.dart';
import 'package:di_cqur/screens/settings/cubits/sim_detail_cubit.dart';

Future<void> openSimSheet(
  BuildContext context,
  List<SimInfoModel> simList, {
  SimDetailModel? savedSim,
  bool isInitial = false,
}) async {
  if (simList.isEmpty) {
    if (context.mounted) {
      context.showError('No SIM cards detected on this device.');
    }
    return;
  }

  await CustomBottomSheet.show(
    context: context,
    showCloseButton: !isInitial,
    child: SimSelectionContent(
      simList: simList,
      savedSim: savedSim,
      isInitial: isInitial,
    ),
  );
}

class SimSelectionContent extends StatefulWidget {
  final List<SimInfoModel> simList;
  final SimDetailModel? savedSim;
  final bool isInitial;

  const SimSelectionContent({
    super.key,
    required this.simList,
    this.savedSim,
    this.isInitial = false,
  });

  @override
  State<SimSelectionContent> createState() => _SimSelectionContentState();
}

class _SimSelectionContentState extends State<SimSelectionContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  int? _selectedSubId;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _animController.forward();
    _loadSelectedSubId();
  }

  Future<void> _loadSelectedSubId() async {
    final subId = await AppPreferences.getSelectedSubId();
    if (mounted) {
      setState(() {
        _selectedSubId = subId ?? widget.savedSim?.subscriptionId;
      });
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleSimTap(SimInfoModel sim, int index) async {
    HapticFeedback.mediumImpact();
    setState(() {
      _selectedSubId = sim.subId;
    });

    final model = SimDetailModel(
      userId: 1,
      carrier: sim.carrierName,
      subscriptionId: sim.subId,
      number: sim.phoneNumber,
      slot: sim.slotIndex,
    );

    await AppPreferences.setSelectedSim(sim.subId);
    await context.read<SimDetailCubit>().addSim(model);

    await Future.delayed(const Duration(milliseconds: 160));
    if (!mounted) return;

    Navigator.pop(context);
    CustomSnackBar.show(
      context,
      message:
          'Primary SIM set to ${sim.carrierName.isNotEmpty ? sim.carrierName : "SIM ${sim.slotIndex + 1}"}',
      status: SnackBarStatus.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CommonContainer(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.primary.commonOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.sim_card_rounded,
                color: colors.primary,
                size: 24,
              ),
            ),
            14.horizontalSpace,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Primary SIM',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                      letterSpacing: -0.3,
                    ),
                  ),
                  3.verticalSpace,
                  Text(
                    'Choose the default SIM card to dispatch commands',
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.onSurfaceVariant,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        22.verticalSpace,
        ...List.generate(widget.simList.length, (index) {
          final sim = widget.simList[index];
          final bool isSelected;
          if (_selectedSubId != null) {
            isSelected = _selectedSubId == sim.subId;
          } else if (widget.savedSim != null) {
            isSelected =
                (widget.savedSim!.subscriptionId != null &&
                    widget.savedSim!.subscriptionId == sim.subId) ||
                (widget.savedSim!.slot != null &&
                    widget.savedSim!.slot == sim.slotIndex);
          } else {
            isSelected = index == 0;
          }

          return _buildAnimatedItem(
            index: index,
            child: _buildSimCard(
              sim: sim,
              isSelected: isSelected,
              onTap: () => _handleSimTap(sim, index),
            ),
          );
        }),

        if (widget.isInitial) ...[
          12.verticalSpace,
          Center(
            child: CommonContainer(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.commonOpacity(0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: colors.onSurfaceVariant,
                  ),
                  6.horizontalSpace,
                  Text(
                    'You can change this anytime in Settings',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        10.verticalSpace,
      ],
    );
  }

  Widget _buildAnimatedItem({required int index, required Widget child}) {
    final animation = CurvedAnimation(
      parent: _animController,
      curve: Interval(
        (index * 0.15).clamp(0.0, 0.7),
        1.0,
        curve: Curves.easeOutCubic,
      ),
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.2),
        end: Offset.zero,
      ).animate(animation),
      child: FadeTransition(
        opacity: animation,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: child,
        ),
      ),
    );
  }

  Widget _buildSimCard({
    required SimInfoModel sim,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    final carrierTitle = sim.carrierName.isNotEmpty
        ? sim.carrierName
        : 'SIM ${sim.slotIndex + 1}';
    final simSubtitle = sim.phoneNumber.isNotEmpty
        ? sim.phoneNumber
        : 'Slot ${sim.slotIndex + 1} • SubID ${sim.subId}';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: isSelected
            ? colors.primary.commonOpacity(0.09)
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected
              ? colors.primary
              : colors.outlineVariant.commonOpacity(0.35),
          width: isSelected ? 2 : 1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: colors.primary.commonOpacity(0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : [
                BoxShadow(
                  color: colors.shadow.commonOpacity(0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: colors.primary.commonOpacity(0.12),
          highlightColor: colors.primary.commonOpacity(0.06),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // SIM Avatar Badge
                CommonContainer(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isSelected
                          ? [colors.primary, colors.primary.commonOpacity(0.8)]
                          : [
                              colors.surfaceContainerHighest,
                              colors.surfaceContainerHighest.commonOpacity(0.7),
                            ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: colors.primary.commonOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : [],
                  ),
                  child: Center(
                    child: Text(
                      '${sim.slotIndex + 1}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: isSelected
                            ? colors.onPrimary
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),

                14.horizontalSpace,

                // Info Text
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              carrierTitle,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                                color: colors.onSurface,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          8.horizontalSpace,
                          CommonContainer(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? colors.primary.commonOpacity(0.12)
                                  : colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'SLOT ${sim.slotIndex + 1}',
                              style: TextStyle(
                                color: isSelected
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                                fontWeight: FontWeight.w800,
                                fontSize: 9.5,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      3.verticalSpace,
                      Text(
                        simSubtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                8.horizontalSpace,

                // Check Indicator
                CommonContainer(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colors.primary
                        : colors.surfaceContainerHighest.commonOpacity(0.6),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isSelected
                        ? Icons.check_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: isSelected
                        ? colors.onPrimary
                        : colors.onSurfaceVariant,
                    size: isSelected ? 18 : 16,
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

class SimSelectionSheet extends StatelessWidget {
  final List<String> simNumbers;
  final String selectedSim;
  final ValueChanged<String> onSimSelected;

  const SimSelectionSheet({
    super.key,
    required this.simNumbers,
    required this.selectedSim,
    required this.onSimSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CommonContainer(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.primary.commonOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.sim_card_outlined,
                color: colors.primary,
                size: 22,
              ),
            ),
            12.horizontalSpace,
            Text(
              'Select SIM Number',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        16.verticalSpace,
        ...simNumbers.map((sim) {
          final isSelected = sim == selectedSim;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.primary.commonOpacity(0.09)
                    : colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? colors.primary
                      : colors.outlineVariant.commonOpacity(0.35),
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSimSelected(sim);
                    Navigator.pop(context);
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.sim_card_rounded,
                          color: isSelected
                              ? colors.primary
                              : colors.onSurfaceVariant,
                          size: 22,
                        ),
                        14.horizontalSpace,
                        Expanded(
                          child: Text(
                            sim,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Icon(
                            Icons.check_circle_rounded,
                            color: colors.primary,
                            size: 20,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
        10.verticalSpace,
      ],
    );
  }
}
