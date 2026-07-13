import 'package:di_cqur/cubits/sim_detail/sim_detail_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_sim_data/sim_data_model.dart';

import '../../db/db_model/sim_detail_model.dart';

void openSimSheet(BuildContext context , SimDetailModel? savedSim , List<SimDataModel> simData) {
  final colors = Theme.of(context).colorScheme;

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: simData.map((sim) {
            final selected = savedSim?.slot == sim.simSlotIndex;
            return ListTile(
              leading: Icon(Icons.sim_card, color: colors.primary),
              title: Text(sim.carrierName),
              subtitle: Text('Slot ${sim.simSlotIndex + 1}'),
              trailing: selected
                  ? Icon(Icons.check_circle, color: colors.primary)
                  : Icon(Icons.check_circle_outline, color: colors.primary),
              onTap: () {
                Navigator.pop(context);
                confirmSim(context,sim, savedSim);
              },
            );
          }).toList(),
        ),
      ),
    ),
  );
}

void confirmSim(BuildContext context ,SimDataModel sim, SimDetailModel? savedSim) {
  final model = SimDetailModel(
    id: savedSim?.id,
    userId: 1,
    carrier: sim.carrierName,
    subscriptionId: sim.subscriptionId,
    number: sim.phoneNumber,
    slot: sim.simSlotIndex,
  );

  if (savedSim == null) {
    context.read<SimDetailCubit>().addSim(model);
  } else {
    context.read<SimDetailCubit>().updateSim(model);
  }
}
