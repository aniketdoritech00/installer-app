import 'package:bloc/bloc.dart';
import 'package:meta/meta.dart';

import '../../repository/setting_table_repo.dart';

part 'app_setting_state.dart';


class SettingsCubit extends Cubit<SettingsState> {
  final SettingsRepository repo;

  SettingsCubit(this.repo) : super(SettingsInitial());

  Future<void> loadSettings() async {
    emit(SettingsLoading());
    try {
      final list = await repo.getAll();
      final map = {for (var s in list) s.key: s.value};
      emit(SettingsLoaded(map));
    } catch (e) {
      emit(SettingsError(e.toString()));
    }
  }

  Future<void> setSetting(String key, String value) async {
    await repo.set(key, value);
    loadSettings();
  }

  Future<void> removeSetting(String key) async {
    await repo.remove(key);
    loadSettings();
  }

  Future<void> clearAll() async {
    await repo.clear();
    emit(SettingsLoaded({}));
  }
}


//
// context.read<SettingsCubit>().setSetting('theme', 'dark'); , BlocBuilder<SettingsCubit, SettingsState>(
// builder: (context, state) {
// if (state is SettingsLoaded) {
// final theme = state.settings['theme'] ?? 'light';
// return Text('Theme: $theme');
// }
// return CircularProgressIndicator();
// },
// );
//