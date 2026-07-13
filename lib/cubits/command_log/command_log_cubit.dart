import 'package:bloc/bloc.dart';
import 'package:meta/meta.dart';

import '../../db/db_model/command_log_model.dart';
import '../../repository/create_command_log.dart';

part 'command_log_state.dart';

class CommandLogCubit extends Cubit<CommandLogState> {
  final CommandLogRepository repo = CommandLogRepository();

  CommandLogCubit() : super(CommandLogInitial());

  Future<void> loadLogs() async {
    emit(CommandLogLoading());
    try {
      final logs = await repo.getAll();
      emit(CommandLogLoaded(logs));
    } catch (e) {
      emit(CommandLogError(e.toString()));
    }
  }

  Future<void> addLog(CommandLog log) async {
    await repo.insert(log);
    loadLogs(); // refresh UI
  }

  Future<void> clearLogs() async {
    await repo.clear();
    emit(CommandLogLoaded([]));
  }
}


// context.read<CommandLogCubit>().addLog(
// CommandLog(
// userId: 1,
// phoneNo: '9876543210',
// command: 'ARM',
// sentAt: DateTime.now().toIso8601String(),
// status: 'sent',
// ),
// );
