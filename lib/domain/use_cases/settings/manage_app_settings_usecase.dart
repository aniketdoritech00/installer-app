import '../../entities/app_setting_entity.dart';
import '../../repositories/app_setting_repository.dart';

class ManageAppSettingsUseCase {
  final IAppSettingRepository repository;

  ManageAppSettingsUseCase(this.repository);

  Future<List<AppSettingEntity>> getAll() async {
    return await repository.getAll();
  }

  Future<String?> get(String key) async {
    return await repository.get(key);
  }

  Future<void> set(String key, String value) async {
    await repository.set(key, value);
  }

  Future<void> remove(String key) async {
    await repository.remove(key);
  }

  Future<void> clear() async {
    await repository.clear();
  }
}
