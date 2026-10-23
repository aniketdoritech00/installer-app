import '../entities/sim_detail_entity.dart';

abstract class ISimDetailRepository {
  Future<SimDetailEntity?> getByUserId(int userId);
  Future<int> saveSimDetail(SimDetailEntity simDetail);
  Future<void> deleteByUserId(int userId);
}
