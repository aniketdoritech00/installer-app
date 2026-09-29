import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';

part 'disabled_devices_state.dart';

class DisabledDevicesCubit extends Cubit<DisabledDevicesState> {
  final SiteRepository _repository;

  DisabledDevicesCubit({SiteRepository? repository})
      : _repository = repository ?? SiteRepository(),
        super(DisabledDevicesInitial());

  Future<void> loadDisabledSites() async {
    emit(DisabledDevicesLoading());
    try {
      final sites = await _repository.getAll();
      final disabled = sites.where((s) => s.isEnable == 0).toList();
      emit(DisabledDevicesLoaded(disabled));
    } catch (e) {
      emit(DisabledDevicesError('Failed to load disabled devices: $e'));
    }
  }

  Future<void> enableDevice(String mobile) async {
    try {
      await _repository.updateDeviceStatus(mobile, 1);
      await loadDisabledSites();
    } catch (e) {
      emit(DisabledDevicesError('Failed to enable device: $e'));
    }
  }
}
