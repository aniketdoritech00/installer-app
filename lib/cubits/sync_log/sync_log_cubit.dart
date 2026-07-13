import 'package:bloc/bloc.dart';
import 'package:di_cqur/db/db_model/settings_model/sync_log_model.dart';
import 'package:meta/meta.dart';

import '../../repository/sync_repo.dart';

part 'sync_log_state.dart';

class SyncLogCubit extends Cubit<SyncLogState> {
  final SyncLogRepository repo;

  // Passing the repository through the constructor is better for testing/DI
  SyncLogCubit(this.repo) : super(SyncLogInitial());

  /// Fetches logs for the user.
  /// The UI will receive a list of SyncLogModels containing the split date/time.
  Future<void> sendSyncCommand(SyncLogModel model) async {


  }

  Future<void> syncLogActivity(String userId) async {
    emit(SyncLogLoading());
    try {
      final data = await repo.getByUser(userId);
      emit(SyncLogLoaded(data));
    } catch (e) {
      emit(SyncLogError("Load Error: ${e.toString()}"));
    }
  }

  /// Adds a new activity.
  /// The model automatically handles activity_date, activity_time, and created_at.
  Future<void> addSyncLog({required String userId,required SyncLogModel model}) async {
    try {


      await repo.insert(model);

      // Refresh the list so the UI reflects the new database entry
      await syncLogActivity(userId);
    } catch (e) {
      emit(SyncLogError("Save Error: ${e.toString()}"));
    }
  }

  /// Clears data for a specific user and updates state
  Future<void> clearSyncLog(String userId) async {
    try {
      await repo.clearUser(userId);
      emit(SyncLogLoaded(const []));
    } catch (e) {
      emit(SyncLogError("Clear Error: ${e.toString()}"));
    }
  }

  // Future<void> _sendSMS(String phoneNo, String command) async {
  //   if (!await _hasSmsPermission()) return;
  //   final SimDetailModel? simDetailModel = await simDetailRepository.getSim();
  //   // if (simDetailModel?.subscriptionId != null) {
  //
  //   final subId = simDetailModel?.subscriptionId;
  //   if (subId == null) {
  //     emit(
  //       state.copyWith(
  //         isLoading: false,
  //         status: "Select Sim first",
  //         statusColor: Colors.red,
  //         buttonIndex: -1,
  //         errorMessage: 'Please select sim card.',
  //       ),
  //     );
  //     return;
  //   }
  //   await _telephony
  //       .sendSms(
  //     to: phoneNo,
  //     message: command,
  //     subscriptionId: subId,
  //     statusListener: _smsStatusListener,
  //   )
  //       .then((_) {
  //     _startListeningSms();
  //   });
  // }
}
