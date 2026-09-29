import '../../entities/site_entity.dart';
import '../../repositories/site_repository.dart';

class AddSiteUseCase {
  final ISiteRepository repository;

  AddSiteUseCase(this.repository);

  Future<int> call(SiteEntity site) async {
    return await repository.addSite(site);
  }
}
