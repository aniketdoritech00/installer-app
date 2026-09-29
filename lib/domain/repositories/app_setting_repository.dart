import '../entities/app_setting_entity.dart';

abstract class IAppSettingRepository {
  Future<List<AppSettingEntity>> getAll();
  Future<String?> get(String key);
  Future<void> set(String key, String value);
  Future<void> remove(String key);
  Future<void> clear();
}
