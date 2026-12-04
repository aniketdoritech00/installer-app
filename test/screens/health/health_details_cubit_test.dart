import 'dart:async';

import 'package:di_cqur/core/constants/app_enums.dart';
import 'package:di_cqur/core/constants/app_singleton.dart';
import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/domain/repositories/command_repository.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/health/health_details/cubits/health_details_cubit.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDeviceStatusRepository extends DeviceStatusRepository {
  _FakeDeviceStatusRepository(this.status);

  final DeviceStatus status;

  @override
  Future<DeviceStatus?> getLatestByPhone(String phoneNo) async => status;
}

class _FakeSiteRepository extends SiteRepository {
  _FakeSiteRepository([this.site]);

  final SiteMasterModel? site;

  @override
  Future<SiteMasterModel?> getByPhone(String phone) async => site;
}

class _FakeCommandRepository implements ICommandRepository {
  final List<PendingCommand> commands = [];
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Future<List<PendingCommand>> getAllActiveCommands() async =>
      commands.where((c) => c.status.isActive).toList();

  @override
  Future<PendingCommand?> getCommandById(int id) async {
    for (final c in commands) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  Stream<PendingCommand?> watchCommand(int commandId) {
    late final StreamController<PendingCommand?> controller;
    StreamSubscription<void>? sub;
    controller = StreamController<PendingCommand?>(
      onListen: () async {
        sub = _changes.stream.listen((_) async {
          final latest = await getCommandById(commandId);
          if (!controller.isClosed) {
            controller.add(latest);
          }
        });
        final initial = await getCommandById(commandId);
        if (!controller.isClosed) {
          controller.add(initial);
        }
      },
      onCancel: () async {
        await sub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<bool> updateCommandStatus({
    required int id,
    required CommandStatus status,
    int? attempt,
    int? lastSentAt,
    int? deadlineAt,
    int? resolvedAt,
    CommandStatus? expectedCurrentStatus,
  }) async {
    final idx = commands.indexWhere((c) => c.id == id);
    if (idx == -1) return false;
    commands[idx] = commands[idx].copyWith(
      status: status,
      attempt: attempt ?? commands[idx].attempt,
      lastSentAt: lastSentAt ?? commands[idx].lastSentAt,
      deadlineAt: deadlineAt ?? commands[idx].deadlineAt,
      resolvedAt: resolvedAt ?? commands[idx].resolvedAt,
    );
    notifyListeners();
    return true;
  }

  @override
  void notifyListeners() {
    _changes.add(null);
  }

  Future<void> dispose() async {
    await _changes.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

SiteMasterModel _site({int id = 1, String phone = '1234567890'}) =>
    SiteMasterModel(
      id: id,
      siteName: 'Site $id',
      address: '',
      panelType: 'Guard NG',
      panelModel: '',
      panelUserID: '01',
      simNumber: phone,
      smsProtocolType: '',
      panelPin: '1234',
      timeZone: '',
      businessHours: '',
      contactPersonDetails: '',
      numberOfZone: '4',
      createdAt: '',
      isEnable: 1,
    );

DeviceStatus _status(String receivedAt) => DeviceStatus(
  phoneNo: '1234567890',
  mainsPower: 'Yes',
  solarPower: '',
  battery: 'OK',
  signal: '',
  systemStatus: 'Normal',
  wiredStatus: '',
  rfStatus: '',
  wiredAlarm: '',
  rfAlarm: '',
  extAlarm: '',
  receivedAt: receivedAt,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'clears restored health loader when response arrived while app was closed',
    () async {
      SharedPreferences.setMockInitialValues({});
      await AppPreferences.init();

      const phone = '1234567890';
      final requestTime = DateTime.now().subtract(const Duration(seconds: 30));
      final receivedAt = DateTime.now();
      await AppPreferences.put(
        'health_req_start_$phone',
        requestTime.millisecondsSinceEpoch,
      );
      final response = _status(receivedAt.toIso8601String());

      final cubit = HealthDetailsCubit(
        repository: _FakeDeviceStatusRepository(response),
        siteRepository: _FakeSiteRepository(),
      );

      await cubit.initialize(phoneNo: phone, initialDevice: response);

      expect(cubit.state.isHealthLoading, isFalse);
      expect(cubit.state.remainingHealthSeconds, 0);
      expect(await AppPreferences.get('health_req_start_$phone', 0), 0);

      await cubit.close();
    },
  );

  test(
    'resolves Fire Guard flag from site repository even when AppSingleton starts false',
    () async {
      SharedPreferences.setMockInitialValues({});
      await AppPreferences.init();
      AppSingleton.isFireGuard = false;
      AppSingleton.panelType = PanelType.guardNg;

      const phone = '1234567890';
      final response = _status(DateTime.now().toIso8601String());
      final fireSite = SiteMasterModel(
        id: null,
        siteName: 'Fire Site',
        address: '',
        panelType: 'Fire Guard',
        panelModel: '',
        panelUserID: '01',
        simNumber: phone,
        smsProtocolType: '',
        panelPin: '1234',
        timeZone: '',
        businessHours: '',
        contactPersonDetails: '',
        numberOfZone: '4',
        createdAt: '',
        isEnable: 1,
      );

      final cubit = HealthDetailsCubit(
        repository: _FakeDeviceStatusRepository(response),
        siteRepository: _FakeSiteRepository(fireSite),
      );

      await cubit.initialize(phoneNo: phone, initialDevice: response);

      expect(cubit.state.isFireGuard, isTrue);
      expect(AppSingleton.isFireGuard, isTrue);
      expect(AppSingleton.panelType, PanelType.fireGuard);

      await cubit.close();
    },
  );

  test(
    'ignores stale device status before _healthRequestTime and resolves on fresh status',
    () async {
      SharedPreferences.setMockInitialValues({});
      await AppPreferences.init();

      const phone = '1234567890';
      final requestTime = DateTime.now();
      final staleTime = requestTime.subtract(const Duration(minutes: 5));
      await AppPreferences.put(
        'health_req_start_$phone',
        requestTime.millisecondsSinceEpoch,
      );

      final staleStatus = _status(staleTime.toIso8601String());
      final freshStatus = _status(
        requestTime.add(const Duration(seconds: 2)).toIso8601String(),
      );

      final cubit = HealthDetailsCubit(
        repository: _FakeDeviceStatusRepository(staleStatus),
        siteRepository: _FakeSiteRepository(),
      );

      await cubit.initialize(phoneNo: phone, initialDevice: staleStatus);
      expect(cubit.state.isHealthLoading, isTrue);

      await cubit.handleIncomingDeviceStatus(staleStatus);
      expect(cubit.state.isHealthLoading, isTrue);

      await cubit.handleIncomingDeviceStatus(freshStatus);
      expect(cubit.state.isHealthLoading, isFalse);
      expect(
        cubit.state.actionSuccess,
        'Health status updated successfully.',
      );

      await cubit.close();
    },
  );

  test(
    'does not restore health or zone loader when command was aborted on another screen',
    () async {
      SharedPreferences.setMockInitialValues({});
      await AppPreferences.init();

      const phone = '1234567890';
      final now = DateTime.now();
      await AppPreferences.put(
        'health_req_start_$phone',
        now.millisecondsSinceEpoch,
      );
      await AppPreferences.put(
        'zone_req_start_$phone',
        now.millisecondsSinceEpoch,
      );

      final commandRepo = _FakeCommandRepository();
      commandRepo.commands.addAll([
        PendingCommand(
          id: 1,
          panelId: 1,
          command: 'STATUS',
          commandKey: CommandKey.healthCheck,
          status: CommandStatus.cancelled,
          createdAt: now.millisecondsSinceEpoch,
        ),
        PendingCommand(
          id: 2,
          panelId: 1,
          command: 'Test Label',
          commandKey: CommandKey.zoneUpdate,
          status: CommandStatus.cancelled,
          createdAt: now.millisecondsSinceEpoch,
        ),
      ]);

      final status = _status(
        now.subtract(const Duration(minutes: 5)).toIso8601String(),
      );
      final cubit = HealthDetailsCubit(
        repository: _FakeDeviceStatusRepository(status),
        siteRepository: _FakeSiteRepository(_site(id: 1, phone: phone)),
        commandRepository: commandRepo,
      );

      await cubit.initialize(phoneNo: phone, initialDevice: status);

      expect(cubit.state.isHealthLoading, isFalse);
      expect(cubit.state.remainingHealthSeconds, 0);
      expect(cubit.state.isZoneLoading, isFalse);
      expect(cubit.state.remainingZoneSeconds, 0);
      expect(await AppPreferences.get('health_req_start_$phone', 0), 0);
      expect(await AppPreferences.get('zone_req_start_$phone', 0), 0);

      await cubit.close();
      await commandRepo.dispose();
    },
  );

  test(
    'restores active health loader and stops immediately when command is aborted afterwards',
    () async {
      SharedPreferences.setMockInitialValues({});
      await AppPreferences.init();

      const phone = '1234567890';
      final now = DateTime.now();
      await AppPreferences.put(
        'health_req_start_$phone',
        now.millisecondsSinceEpoch,
      );

      final commandRepo = _FakeCommandRepository();
      commandRepo.commands.add(
        PendingCommand(
          id: 10,
          panelId: 1,
          command: 'STATUS',
          commandKey: CommandKey.healthCheck,
          status: CommandStatus.waiting,
          createdAt: now.millisecondsSinceEpoch,
        ),
      );

      final status = _status(
        now.subtract(const Duration(minutes: 5)).toIso8601String(),
      );
      final cubit = HealthDetailsCubit(
        repository: _FakeDeviceStatusRepository(status),
        siteRepository: _FakeSiteRepository(_site(id: 1, phone: phone)),
        commandRepository: commandRepo,
      );

      await cubit.initialize(phoneNo: phone, initialDevice: status);
      expect(cubit.state.isHealthLoading, isTrue);

      await commandRepo.updateCommandStatus(
        id: 10,
        status: CommandStatus.cancelled,
        resolvedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(cubit.state.isHealthLoading, isFalse);
      expect(cubit.state.remainingHealthSeconds, 0);
      expect(await AppPreferences.get('health_req_start_$phone', 0), 0);

      await cubit.close();
      await commandRepo.dispose();
    },
  );
}
