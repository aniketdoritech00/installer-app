import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';

part 'health_details_state.dart';

class HealthDetailsCubit extends Cubit<HealthDetailsState> {
  final DeviceStatusRepository _repository;

  HealthDetailsCubit({DeviceStatusRepository? repository})
      : _repository = repository ?? DeviceStatusRepository(),
        super(HealthDetailsInitial());

  Future<void> loadDeviceHealth(String phoneNo) async {
    emit(HealthDetailsLoading());
    try {
      final latest = await _repository.getLatestByPhone(phoneNo);
      if (latest != null) {
        emit(HealthDetailsLoaded(latest));
      } else {
        emit(HealthDetailsInitial());
      }
    } catch (e) {
      emit(HealthDetailsError('Failed to load device health details: $e'));
    }
  }
}
