import '../../entities/site_entity.dart';
import '../../repositories/site_repository.dart';

class GetSitesUseCase {
  final ISiteRepository repository;

  GetSitesUseCase(this.repository);

  Future<List<SiteEntity>> call() async {
    return await repository.getAllSites();
  }
}
