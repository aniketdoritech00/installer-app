import 'package:bloc/bloc.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/sync_log_model.dart';
import 'package:di_cqur/screens/timing_and_protection/repositories/sync_repo.dart';

part 'sync_log_state.dart';

class SyncLogCubit extends Cubit<SyncLogState> {
  final SyncLogRepository repo;

  SyncLogCubit(this.repo) : super(SyncLogInitial());

  Future<void> sendSyncCommand(SyncLogModel model) async {}

  Future<void> syncLogActivity(String userId) async {
    emit(SyncLogLoading());
    try {
      final data = await repo.getByUser(userId);
      emit(SyncLogLoaded(data));
    } catch (e) {
      emit(SyncLogError("Load Error: ${e.toString()}"));
    }
  }

  Future<void> addSyncLog({required String userId, required SyncLogModel model}) async {
    try {
      await repo.insert(model);
      await syncLogActivity(userId);
    } catch (e) {
      emit(SyncLogError("Save Error: ${e.toString()}"));
    }
  }

  Future<void> clearSyncLog(String userId) async {
    try {
      await repo.clearUser(userId);
      emit(SyncLogLoaded(const []));
    } catch (e) {
      emit(SyncLogError("Clear Error: ${e.toString()}"));
    }
  }
}
