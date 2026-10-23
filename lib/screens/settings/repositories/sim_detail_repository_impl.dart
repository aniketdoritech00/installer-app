import 'package:di_cqur/domain/entities/sim_detail_entity.dart';
import 'package:di_cqur/domain/repositories/sim_detail_repository.dart';
import 'package:di_cqur/screens/settings/repositories/sim_details_repo.dart';
import 'package:di_cqur/data/models/sim_detail_model.dart';

class SimDetailRepositoryImpl implements ISimDetailRepository {
  final SimDetailRepository localRepo;

  SimDetailRepositoryImpl(this.localRepo);

  SimDetailEntity _toEntity(SimDetailModel model) {
    return SimDetailEntity(
      id: model.id,
      userId: model.userId,
      carrier: model.carrier,
      subscriptionId: model.subscriptionId,
      number: model.number,
      slot: model.slot,
    );
  }

  SimDetailModel _toModel(SimDetailEntity entity) {
    return SimDetailModel(
      id: entity.id,
      userId: entity.userId,
      carrier: entity.carrier,
      subscriptionId: entity.subscriptionId,
      number: entity.number,
      slot: entity.slot,
    );
  }

  @override
  Future<SimDetailEntity?> getByUserId(int userId) async {
    final model = await localRepo.getByUser(userId);
    return model != null ? _toEntity(model) : null;
  }

  @override
  Future<int> saveSimDetail(SimDetailEntity simDetail) async {
    return await localRepo.insert(_toModel(simDetail));
  }

  @override
  Future<void> deleteByUserId(int userId) async {
    await localRepo.deleteByUser(userId);
  }
}
