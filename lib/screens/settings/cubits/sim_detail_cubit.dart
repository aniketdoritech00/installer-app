import 'package:di_cqur/screens/settings/repositories/sim_details_repo.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:di_cqur/domain/entities/sim_detail_entity.dart';
import 'package:di_cqur/domain/use_cases/settings/get_sim_details_usecase.dart';
import 'package:di_cqur/core/di/injection_container.dart';
import 'package:di_cqur/data/models/sim_detail_model.dart';

part 'sim_detail_state.dart';

class SimDetailCubit extends Cubit<SimDetailState> {
  final GetSimDetailsUseCase _useCase;
  final SimDetailRepository repository = SimDetailRepository();

  SimDetailCubit({GetSimDetailsUseCase? useCase})
      : _useCase = useCase ?? sl<GetSimDetailsUseCase>(),
        super(SimDetailInitial());

  Future<void> loadByUser(int userId) async {
    debugPrint('🟡 loadByUser called with userId = $userId');
    emit(SimDetailLoading());

    try {
      final simEntity = await _useCase.execute(userId);
      final simModel = simEntity != null
          ? SimDetailModel(
              id: simEntity.id,
              userId: simEntity.userId,
              carrier: simEntity.carrier,
              subscriptionId: simEntity.subscriptionId,
              number: simEntity.number,
              slot: simEntity.slot,
            )
          : null;

      emit(SimDetailLoaded(simModel));
    } catch (e, st) {
      debugPrint('🔴 loadByUser error: $e');
      debugPrintStack(stackTrace: st);
      emit(SimDetailError(e.toString()));
    }
  }

  Future<void> addSim(SimDetailModel model) async {
    try {
      final entity = SimDetailEntity(
        id: model.id,
        userId: model.userId,
        carrier: model.carrier,
        subscriptionId: model.subscriptionId,
        number: model.number,
        slot: model.slot,
      );
      await _useCase.save(entity);
      await loadByUser(model.userId);
    } catch (e, stack) {
      debugPrint("❌ Error in addSim(): $e");
      debugPrint("📍 StackTrace: $stack");
      emit(SimDetailError(e.toString()));
    }
  }

  Future<void> updateSim(SimDetailModel model) async {
    try {
      await repository.update(model);
      await loadByUser(model.userId);
    } catch (e) {
      emit(SimDetailError(e.toString()));
    }
  }

  Future<void> deleteSim(int simId, int userId) async {
    try {
      await repository.delete(simId);
      await loadByUser(userId);
    } catch (e) {
      emit(SimDetailError(e.toString()));
    }
  }

  void reset() {
    emit(SimDetailInitial());
  }
}
