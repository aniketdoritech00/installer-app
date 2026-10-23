import 'package:di_cqur/domain/entities/app_setting_entity.dart';
import 'package:di_cqur/domain/repositories/app_setting_repository.dart';
import 'package:di_cqur/screens/settings/repositories/setting_table_repo.dart';
import 'package:di_cqur/data/models/app_setting.dart';

class AppSettingRepositoryImpl implements IAppSettingRepository {
  final SettingsRepository localRepo;

  AppSettingRepositoryImpl(this.localRepo);

  AppSettingEntity _toEntity(AppSetting model) {
    return AppSettingEntity(key: model.key, value: model.value);
  }

  @override
  Future<List<AppSettingEntity>> getAll() async {
    final models = await localRepo.getAll();
    return models.map(_toEntity).toList();
  }

  @override
  Future<String?> get(String key) async {
    return await localRepo.get(key);
  }

  @override
  Future<void> set(String key, String value) async {
    await localRepo.set(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await localRepo.remove(key);
  }

  @override
  Future<void> clear() async {
    await localRepo.clear();
  }
}
