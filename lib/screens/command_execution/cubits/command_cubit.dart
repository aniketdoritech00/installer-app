import 'package:di_cqur/core/services/command_dispatcher.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/domain/repositories/command_repository.dart';
import 'package:di_cqur/domain/use_cases/command/enqueue_command_use_case.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';

class CommandCubit extends Cubit<CommandState> with WidgetsBindingObserver {
  final CommandDispatcher dispatcher;
  final EnqueueCommandUseCase enqueueCommandUseCase;
  final ICommandRepository commandRepository;

  StreamSubscription<PendingCommand?>? _globalCommandSubscription;
  Timer? _autoDismissTimer;

  CommandCubit({
    required this.dispatcher,
    required this.enqueueCommandUseCase,
    required this.commandRepository,
  }) : super(CommandState.initial()) {
    WidgetsBinding.instance.addObserver(this);
    _initGlobalWatcher();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      onAppResumed();
    }
  }

  /// Called when app comes back to the foreground to reconcile active overlay state
  Future<void> onAppResumed() async {
    final currentActive = state.activeCommand;
    if (currentActive == null) return;

    // 1. If currently showing a terminal state (success/failed)
    if (currentActive.status.isTerminal) {
      final resolvedAt = currentActive.resolvedAt;
      final now = DateTime.now().millisecondsSinceEpoch;
      // If resolved more than 3 seconds ago, dismiss immediately
      if (resolvedAt != null && (now - resolvedAt) >= 3000) {
        dismissCommand();
        return;
      } else {
        _scheduleAutoDismiss(currentActive);
        return;
      }
    }

    // 2. If it was active (waiting/queued), check DB directly
    final activeId = currentActive.id;
    if (activeId != null) {
      try {
        final fromDb = await commandRepository.getCommandById(activeId);
        if (fromDb == null) {
          dismissCommand();
          return;
        }

        if (fromDb.status.isTerminal) {
          emit(
            state.copyWith(
              activeCommand: fromDb,
              isLoading: false,
              clearActiveCommand: false,
            ),
          );
          final resolvedAt = fromDb.resolvedAt;
          final now = DateTime.now().millisecondsSinceEpoch;
          if (resolvedAt != null && (now - resolvedAt) >= 3000) {
            dismissCommand();
          } else {
            _scheduleAutoDismiss(fromDb);
          }
          return;
        }

        // Check if deadline has passed while in background
        final deadline = fromDb.deadlineAt;
        if (deadline != null &&
            DateTime.now().millisecondsSinceEpoch >= deadline) {
          dispatcher.pumpGlobal();
        }
      } catch (e) {
        debugPrint('[CommandCubit] onAppResumed error: $e');
      }
    }
  }

  void _scheduleAutoDismiss(PendingCommand cmd) {
    _autoDismissTimer?.cancel();
    _autoDismissTimer = Timer(const Duration(seconds: 3), () {
      if (!isClosed && state.activeCommand?.id == cmd.id) {
        emit(state.copyWith(clearActiveCommand: true, isLoading: false));
      }
    });
  }

  void _initGlobalWatcher() {
    _globalCommandSubscription = commandRepository
        .watchGlobalActiveCommand()
        .listen(
          (cmd) async {
            if (cmd != null) {
              _autoDismissTimer?.cancel();
              emit(
                state.copyWith(
                  activeCommand: cmd,
                  clearActiveCommand: false,
                  isLoading: false,
                ),
              );
            } else {
              final currentActive = state.activeCommand;
              if (currentActive != null) {
                if (!currentActive.status.isTerminal) {
                  final activeId = currentActive.id;
                  if (activeId != null) {
                    try {
                      final fromDb =
                          await commandRepository.getCommandById(activeId);
                      if (fromDb != null && fromDb.status.isTerminal) {
                        emit(
                          state.copyWith(
                            activeCommand: fromDb,
                            isLoading: false,
                            clearActiveCommand: false,
                          ),
                        );
                        _scheduleAutoDismiss(fromDb);
                        return;
                      }

                      // Wait with timeout in case DB notification is about to arrive
                      final finalCmd = await commandRepository
                          .watchCommand(activeId)
                          .firstWhere((c) => c != null && c.status.isTerminal)
                          .timeout(
                            const Duration(seconds: 2),
                            onTimeout: () => fromDb,
                          );

                      if (finalCmd != null && finalCmd.status.isTerminal) {
                        emit(
                          state.copyWith(
                            activeCommand: finalCmd,
                            isLoading: false,
                            clearActiveCommand: false,
                          ),
                        );
                        _scheduleAutoDismiss(finalCmd);
                      } else {
                        dismissCommand();
                      }
                    } catch (e) {
                      debugPrint('Error fetching final command state: $e');
                      dismissCommand();
                    }
                  } else {
                    dismissCommand();
                  }
                } else {
                  // It is already terminal; ensure auto-dismiss
                  _scheduleAutoDismiss(currentActive);
                }
              }
            }
          },
          onError: (err) {
            emit(
              state.copyWith(
                clearActiveCommand: true,
                isLoading: false,
                errorMessage: err.toString(),
              ),
            );
          },
        );
  }

  Future<void> sendCommand({
    required int panelId,
    required String rawCommand,
    required CommandKey commandKey,
    int? maxAttempts,
    int priority = 0,
  }) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      await dispatcher.enqueueAndPump(
        panelId: panelId,
        command: rawCommand,
        commandKey: commandKey,
        maxAttempts: maxAttempts,
        priority: priority,
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  void dismissCommand() {
    _autoDismissTimer?.cancel();
    emit(state.copyWith(clearActiveCommand: true, isLoading: false));
  }

  @override
  Future<void> close() {
    WidgetsBinding.instance.removeObserver(this);
    _autoDismissTimer?.cancel();
    _globalCommandSubscription?.cancel();
    return super.close();
  }
}
