
import 'package:di_cqur/screens/settings/repositories/setting_table_repo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:di_cqur/domain/use_cases/settings/manage_app_settings_usecase.dart';
import 'package:di_cqur/core/di/injection_container.dart';

part 'app_setting_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  final ManageAppSettingsUseCase _useCase;
  final SettingsRepository repo = SettingsRepository();

  SettingsCubit({ManageAppSettingsUseCase? useCase})
      : _useCase = useCase ?? sl<ManageAppSettingsUseCase>(),
        super(SettingsInitial());

  Future<void> loadSettings() async {
    emit(SettingsLoading());
    try {
      final list = await _useCase.getAll();
      final map = {for (var s in list) s.key: s.value};
      emit(SettingsLoaded(map));
    } catch (e) {
      emit(SettingsError(e.toString()));
    }
  }

  Future<void> setSetting(String key, String value) async {
    await _useCase.set(key, value);
    await loadSettings();
  }

  Future<void> removeSetting(String key) async {
    await _useCase.remove(key);
    await loadSettings();
  }

  Future<void> clearAll() async {
    await _useCase.clear();
    emit(SettingsLoaded(const {}));
  }
}
