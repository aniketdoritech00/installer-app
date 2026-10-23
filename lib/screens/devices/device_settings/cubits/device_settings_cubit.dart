import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';

part 'device_settings_state.dart';

class DeviceSettingsCubit extends Cubit<DeviceSettingsState> {
  final SiteRepository _repository;

  DeviceSettingsCubit({SiteRepository? repository})
      : _repository = repository ?? SiteRepository(),
        super(DeviceSettingsInitial());

  Future<void> loadSites() async {
    emit(DeviceSettingsLoading());
    try {
      final sites = await _repository.getAll();
      emit(DeviceSettingsLoaded(sites));
    } catch (e) {
      emit(DeviceSettingsError('Failed to load panel settings: $e'));
    }
  }
}
