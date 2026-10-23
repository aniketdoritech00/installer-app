import 'dart:async';

class PanelUserUpdateService {
  static final PanelUserUpdateService _instance =
      PanelUserUpdateService._internal();

  factory PanelUserUpdateService() => _instance;

  PanelUserUpdateService._internal();

  final _updateController = StreamController<PanelUserUpdateEvent>.broadcast();

  Stream<PanelUserUpdateEvent> get onUserUpdated => _updateController.stream;

  void notifyUserUpdated({
    required int userIndex,
    required String updatedTime,
    required String simNumber,
  }) {
    final int calculatedGroupIndex = userIndex ~/ 5;

    _updateController.add(
      PanelUserUpdateEvent(
        groupIndex: calculatedGroupIndex,
        userIndex: userIndex,
        updatedTime: updatedTime,
        simNumber: simNumber,
      ),
    );
  }

  void dispose() {
    _updateController.close();
  }
}

class PanelUserUpdateEvent {
  final int groupIndex;
  final int userIndex;
  final String updatedTime;
  final String simNumber;

  PanelUserUpdateEvent({
    required this.groupIndex,
    required this.userIndex,
    required this.updatedTime,
    required this.simNumber,
  });
}
