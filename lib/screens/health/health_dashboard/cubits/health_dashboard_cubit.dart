import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';

part 'health_dashboard_state.dart';

class HealthDashboardCubit extends Cubit<HealthDashboardState> {
  final DeviceStatusRepository _repository;

  HealthDashboardCubit({DeviceStatusRepository? repository})
      : _repository = repository ?? DeviceStatusRepository(),
        super(HealthDashboardInitial());

  Future<void> loadAll() async {
    emit(HealthDashboardLoading());
    try {
      final list = await _repository.getAll();
      emit(HealthDashboardLoaded(list));
    } catch (e) {
      emit(HealthDashboardError('Failed to load health status: $e'));
    }
  }
}
