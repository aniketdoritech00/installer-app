import '../../entities/sim_detail_entity.dart';
import '../../repositories/sim_detail_repository.dart';

class GetSimDetailsUseCase {
  final ISimDetailRepository repository;

  GetSimDetailsUseCase(this.repository);

  Future<SimDetailEntity?> execute(int userId) async {
    return await repository.getByUserId(userId);
  }

  Future<int> save(SimDetailEntity simDetail) async {
    return await repository.saveSimDetail(simDetail);
  }
}
