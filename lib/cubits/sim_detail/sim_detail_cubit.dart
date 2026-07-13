import 'package:bloc/bloc.dart';
import 'package:flutter/cupertino.dart';
import 'package:meta/meta.dart';

import '../../db/db_model/sim_detail_model.dart';
import '../../repository/sim_details_repo.dart';

part 'sim_detail_state.dart';


class SimDetailCubit extends Cubit<SimDetailState> {
  final SimDetailRepository repository = SimDetailRepository();

  SimDetailCubit() : super(SimDetailInitial());

  /// 🔹 Load SIMs for a user
  /// 🔹 Load SIMs for a user
  Future<void> loadByUser(int userId) async {
    debugPrint('🟡 loadByUser called with userId = $userId');

    emit(SimDetailLoading());

    try {
      final sims = await repository.getByUser(userId);

      //debugPrint('🟢 SIMs fetched: count = ${sims?.length ?? 0}');
      // for (final sim in sims) {
        debugPrint(
          '➡️ SIM: carrier=${sims?.carrier}, number=${sims?.number}, subId=${sims?.subscriptionId}',
        );
      //}

      emit(SimDetailLoaded(sims));
    } catch (e, st) {
      debugPrint('🔴 loadByUser error: $e');
      debugPrintStack(stackTrace: st);
      emit(SimDetailError(e.toString()));
    }
  }

  // Future<void> loadByUser(int userId) async {
  //   emit(SimDetailLoading());
  //   try {
  //     final sims = await repository.getByUser(userId);
  //     emit(SimDetailLoaded(sims));
  //   } catch (e) {
  //     emit(SimDetailError(e.toString()));
  //   }
  // }

  /// 🔹 Add SIM
  Future<void> addSim(SimDetailModel model) async {
    try {
      print("📡 addSim() called");
      print("👤 UserId: ${model.userId}");
      print("📶 Carrier: ${model.carrier}");
      print("📱 Number: ${model.number}");
      print("🪪 SubscriptionId: ${model.subscriptionId}");
      print("📍 Slot: ${model.slot}");

      await repository.insert(model);

      print("✅ SIM inserted successfully in database");

      await loadByUser(model.userId);

      print("🔄 Reloaded SIMs for user: ${model.userId}");
    } catch (e, stack) {
      print("❌ Error in addSim(): $e");
      print("📍 StackTrace: $stack");

      emit(SimDetailError(e.toString()));
    }
  }
  // Future<void> addSim(SimDetailModel model) async {
  //   try {
  //     await repository.insert(model);
  //     loadByUser(model.userId);
  //   } catch (e) {
  //     emit(SimDetailError(e.toString()));
  //   }
  // }

  /// 🔹 Update SIM
  Future<void> updateSim(SimDetailModel model) async {
    try {
      await repository.update(model);
      loadByUser(model.userId);
    } catch (e) {
      emit(SimDetailError(e.toString()));
    }
  }

  /// 🔹 Delete SIM
  Future<void> deleteSim(int simId, int userId) async {
    try {
      await repository.delete(simId);
      loadByUser(userId);
    } catch (e) {
      emit(SimDetailError(e.toString()));
    }
  }

  /// 🔹 Clear state
  void reset() {
    emit(SimDetailInitial());
  }
}
