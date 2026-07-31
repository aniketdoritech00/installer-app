import 'package:di_cqur/cubits/sim_detail/sim_detail_cubit.dart';
import 'package:di_cqur/model/sim_info_model.dart';
import 'package:di_cqur/repository/sim_details_repo.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/splash.dart';
import '../../db/db_model/sim_detail_model.dart';

Future<void> openSimSheet(
  BuildContext context,
  List<SimInfoModel> simData, {
  SimDetailModel? savedSim,
  bool isInitial = false,
}) async {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;

  if (simData.isEmpty) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("No SIM cards found")));
    return;
  }

  await showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    showDragHandle: true,
    enableDrag: !isInitial,
    isDismissible: !isInitial,
    builder: (context) {
      return PopScope(
        canPop: !isInitial,
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 25),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  20.verticalSpace,
                  Text(
                    "Choose SIM Card",
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Select the SIM that will be used for SMS.",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),

                  ...simData.map((sim) {
                    final selected = savedSim?.subscriptionId == sim.subId;

                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: selected
                            ? colors.primaryContainer.commonOpacity(.35)
                            : colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected ? colors.primary : Colors.transparent,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.commonOpacity(.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () async {
                          if (isInitial) {
                           await SimDetailRepository().confirmSim(context, sim);
                            Navigator.pop(context);
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (_) => const SplashScreen()),
                            );
                            return;
                          }
                          final model = SimDetailModel(
                            id: savedSim?.id,
                            userId: 1,
                            carrier: sim.carrierName,
                            subscriptionId: sim.subId,
                            number: sim.phoneNumber,
                            slot: sim.slotIndex,
                          );

                          final cubit = context.read<SimDetailCubit>();

                          if (savedSim == null) {
                            cubit.addSim(model);
                          } else {
                            cubit.updateSim(model);
                          }
                          AppPreferences.setSelectedSim(sim.subId);
                          Navigator.pop(context);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Row(
                            children: [
                              Hero(
                                tag: "sim_${sim.subId}",
                                child: CircleAvatar(
                                  radius: 28,
                                  backgroundColor: selected
                                      ? colors.primary
                                      : colors.primaryContainer,
                                  child: Icon(
                                    Icons.sim_card_rounded,
                                    color: selected
                                        ? Colors.white
                                        : colors.primary,
                                  ),
                                ),
                              ),

                              const SizedBox(width: 16),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      sim.carrierName.isEmpty
                                          ? "Unknown Carrier"
                                          : sim.carrierName,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 6),

                                    Text(
                                      "SIM ${sim.slotIndex + 1}",
                                      style: theme.textTheme.bodySmall,
                                    ),

                                    if (sim.phoneNumber.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        sim.phoneNumber,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                transitionBuilder: (child, animation) =>
                                    ScaleTransition(
                                      scale: animation,
                                      child: child,
                                    ),
                                child: selected
                                    ? Container(
                                        key: const ValueKey("selected"),
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: colors.primary,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.check,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      )
                                    : Container(
                                        key: const ValueKey("unselected"),
                                        width: 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: colors.outlineVariant,
                                            width: 2,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
