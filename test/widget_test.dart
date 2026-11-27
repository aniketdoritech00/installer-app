import 'package:flutter_test/flutter_test.dart';
import 'package:di_cqur/core/router/route_names.dart';
import 'package:di_cqur/core/sync/foreground_sync_observer.dart';
import 'package:di_cqur/domain/entities/site_entity.dart';
import 'package:di_cqur/domain/entities/alarm_entity.dart';
import 'package:di_cqur/domain/entities/device_status_entity.dart';
import 'package:di_cqur/domain/entities/user_entity.dart';
import 'package:di_cqur/domain/entities/zone_entity.dart';
import 'package:di_cqur/domain/entities/panel_user_entity.dart';
import 'package:di_cqur/domain/entities/command_log_entity.dart';

import 'package:di_cqur/domain/repositories/site_repository.dart';
import 'package:di_cqur/domain/repositories/alarm_repository.dart';
import 'package:di_cqur/domain/repositories/control_repository.dart';
import 'package:di_cqur/domain/repositories/user_repository.dart';
import 'package:di_cqur/domain/repositories/zone_repository.dart';
import 'package:di_cqur/domain/repositories/panel_user_repository.dart';

import 'package:di_cqur/domain/use_cases/site/get_sites_use_case.dart';
import 'package:di_cqur/domain/use_cases/alarm/get_alarms_use_case.dart';
import 'package:di_cqur/domain/use_cases/control/send_arm_command_use_case.dart';
import 'package:di_cqur/domain/use_cases/user/get_user_use_case.dart';
import 'package:di_cqur/domain/use_cases/zone/get_zones_use_case.dart';
import 'package:di_cqur/domain/use_cases/panel_user/get_panel_users_use_case.dart';

class FakeSiteRepository implements ISiteRepository {
  final List<SiteEntity> sites = [];

  @override
  Future<List<SiteEntity>> getAllSites() async => sites;

  @override
  Future<int> addSite(SiteEntity site) async {
    sites.add(site);
    return 1;
  }

  @override
  Future<int> deleteSite(int id) async {
    sites.removeWhere((s) => s.id == id);
    return 1;
  }

  @override
  Future<SiteEntity?> getSiteById(int id) async =>
      sites.where((s) => s.id == id).firstOrNull;

  @override
  Future<SiteEntity?> getSiteBySim(String simNumber) async =>
      sites.where((s) => s.simNumber == simNumber).firstOrNull;

  @override
  Future<int> updateDeviceStatus(String simNumber, int isEnable) async => 1;

  @override
  Future<int> updatePanelPin(String simNumber, String pin) async => 1;

  @override
  Future<int> updateProtectionMode(String simNumber, String mode) async => 1;

  @override
  Future<int> updateSite(SiteEntity site) async => 1;
}

class FakeAlarmRepository implements IAlarmRepository {
  final List<AlarmEntity> alerts = [];

  @override
  Future<List<AlarmEntity>> getAllAlerts() async => alerts;

  @override
  Future<List<AlarmEntity>> getAlertsByPhone(String phone) async =>
      alerts.where((a) => a.phoneNumber == phone).toList();

  @override
  Future<int> insertAlert(AlarmEntity alert) async {
    alerts.add(alert);
    return alerts.length;
  }

  @override
  Future<int> acknowledgeAlert(int id) async => 1;

  @override
  Future<int> acknowledgeAllAlerts() async => alerts.length;

  @override
  Future<int> getUnacknowledgedCount() async =>
      alerts.where((a) => a.isUnread).length;

  Future<int> deleteAlert(int id) async => 1;
}

class FakeControlRepository implements IControlRepository {
  final List<String> sentCommands = [];

  @override
  Future<bool> sendArmCommand({
    required String phoneNo,
    required String panelPin,
    required String panelUserId,
  }) async {
    sentCommands.add('ARM:$phoneNo');
    return true;
  }

  @override
  Future<bool> sendDisarmCommand({
    required String phoneNo,
    required String panelPin,
    required String panelUserId,
  }) async {
    sentCommands.add('DISARM:$phoneNo');
    return true;
  }

  @override
  Future<bool> sendHooterCommand({
    required String phoneNo,
    required String panelPin,
    required bool turnOn,
  }) async {
    sentCommands.add('HOOTER:$phoneNo:$turnOn');
    return true;
  }

  @override
  Future<DeviceStatusEntity?> getDeviceStatus(String phoneNo) async => null;

  @override
  Future<int> logCommand(CommandLogEntity command) async => 1;

  @override
  Future<List<CommandLogEntity>> getCommandLogs(String phoneNo) async => [];
}

class FakeUserRepository implements IUserRepository {
  UserEntity? currentUser;

  @override
  Future<UserEntity?> getUserById(int id) async => currentUser;

  @override
  Future<UserEntity?> getFirstUser() async => currentUser;

  @override
  Future<List<UserEntity>> getAllUsers() async =>
      currentUser != null ? [currentUser!] : [];

  @override
  Future<int> insertUser(UserEntity user) async {
    currentUser = user;
    return 1;
  }

  @override
  Future<int> updateUser(UserEntity user) async {
    currentUser = user;
    return 1;
  }

  @override
  Future<int> deleteUser(int id) async {
    currentUser = null;
    return 1;
  }

  @override
  Future<bool> verifyPasscode(String passcode) async =>
      currentUser?.password == passcode;

  @override
  Future<void> savePasscode(String pin) async {}
}

class FakeZoneRepository implements IZoneRepository {
  final List<ZoneEntity> zones = [];

  @override
  Future<List<ZoneEntity>> getZonesBySiteId(int siteId) async =>
      zones.where((z) => z.siteId == siteId).toList();

  @override
  Future<int> insertZone(ZoneEntity zone) async {
    zones.add(zone);
    return 1;
  }

  Future<int> updateZone(ZoneEntity zone) async => 1;

  @override
  Future<int> updateZoneProperty(
    int siteId,
    int zoneIndex,
    bool isActive,
    bool isRfActive,
  ) async => 1;

  @override
  Future<int> updateZoneLabel(int siteId, int zoneIndex, String label) async =>
      1;

  Future<int> updateZoneEnabled(
    int siteId,
    int zoneIndex,
    bool isEnabled,
  ) async => 1;
}

class FakePanelUserRepository implements IPanelUserRepository {
  final List<PanelUserEntity> panelUsers = [];

  @override
  Future<List<PanelUserEntity>> getPanelUsers(String simNumber) async =>
      panelUsers.where((u) => u.panelSimNumber == simNumber).toList();

  @override
  Future<int> insertPanelUser(PanelUserEntity user) async {
    panelUsers.add(user);
    return 1;
  }

  @override
  Future<int> updatePanelUser(PanelUserEntity user) async => 1;

  @override
  Future<int> deletePanelUser(int id) async => 1;
}

void main() {
  group('DI-CQUR Clean Architecture Tests', () {
    test('Verify Core Route Paths', () {
      expect(AppRoutePaths.splash, equals('/'));
      expect(AppRoutePaths.devices, equals('/devices'));
      expect(AppRoutePaths.alarms, equals('/alarms'));
      expect(AppRoutePaths.health, equals('/health'));
      expect(AppRoutePaths.settings, equals('/settings'));
      expect(AppRoutePaths.control, equals('control'));
      expect(AppRoutePaths.addDevice, equals('add'));
      expect(AppRoutePaths.siteSettings, equals('site-settings'));
      expect(AppRoutePaths.zoneSettings, equals('zones'));
      expect(AppRoutePaths.panelUsers, equals('panel-users'));
      expect(AppRoutePaths.dialSettings, equals('dial-settings'));
      expect(AppRoutePaths.protectionMode, equals('protection-mode'));
      expect(AppRoutePaths.changePasscode, equals('change-passcode'));
      expect(AppRoutePaths.switchControl, equals('switch-control'));
      expect(AppRoutePaths.alarmTime, equals('alarm-time'));
      expect(AppRoutePaths.delayTime, equals('delay-time'));
      expect(AppRoutePaths.commandLogs, equals('command-logs'));
      expect(AppRoutePaths.auditLogs, equals('audit-logs'));
      expect(AppRoutePaths.syncTime, equals('sync-time'));
      expect(AppRoutePaths.disabledDevices, equals('disabled-devices'));
      expect(AppRoutePaths.deviceSettings, equals('device-settings'));
      expect(AppRoutePaths.userForm, equals('user-form'));
    });

    test('Verify Core Route Names', () {
      expect(AppRouteNames.splash, equals('splash'));
      expect(AppRouteNames.devices, equals('devices'));
      expect(AppRouteNames.alarms, equals('alarms'));
      expect(AppRouteNames.health, equals('health'));
      expect(AppRouteNames.settings, equals('settings'));
      expect(AppRouteNames.control, equals('control'));
      expect(AppRouteNames.addDevice, equals('addDevice'));
      expect(AppRouteNames.siteSettings, equals('siteSettings'));
      expect(AppRouteNames.zoneSettings, equals('zoneSettings'));
      expect(AppRouteNames.panelUsers, equals('panelUsers'));
      expect(AppRouteNames.dialSettings, equals('dialSettings'));
      expect(AppRouteNames.protectionMode, equals('protectionMode'));
      expect(AppRouteNames.changePasscode, equals('changePasscode'));
      expect(AppRouteNames.switchControl, equals('switchControl'));
      expect(AppRouteNames.alarmTime, equals('alarmTime'));
      expect(AppRouteNames.delayTime, equals('delayTime'));
      expect(AppRouteNames.commandLogs, equals('commandLogs'));
      expect(AppRouteNames.auditLogs, equals('auditLogs'));
      expect(AppRouteNames.syncTime, equals('syncTime'));
      expect(AppRouteNames.disabledDevices, equals('disabledDevices'));
      expect(AppRouteNames.deviceSettings, equals('deviceSettings'));
      expect(AppRouteNames.userForm, equals('userForm'));
    });

    test('Verify ForegroundSyncObserver Singleton Instance', () {
      final instance1 = ForegroundSyncObserver.instance;
      final instance2 = ForegroundSyncObserver.instance;
      expect(identical(instance1, instance2), isTrue);
    });

    test('Verify Pure Domain Entities Creation & Properties', () {
      const site = SiteEntity(
        id: 1,
        siteName: 'Main Warehouse',
        address: 'Sector 62, Noida',
        panelType: 'DI-CQUR',
        panelModel: '16-Zone',
        panelUserID: '01',
        simNumber: '9876543210',
        smsProtocolType: 'None',
        panelPin: '1234',
        timeZone: 'UTC+5:30',
        businessHours: '24/7',
        contactPersonDetails: 'Manager',
        numberOfZone: '16',
        createdAt: '2026-09-21',
        isEnable: 1,
      );
      expect(site.isActive, isTrue);
      expect(site.siteName, equals('Main Warehouse'));

      final alarm = AlarmEntity(
        id: 10,
        phoneNumber: '9876543210',
        alertType: 'DIGITALS ALERT',
        dateTime: DateTime.now(),
        operator: 'Airtel',
        eventType: 'BURGLARY',
        message: 'Zone 01 Perimeter breached',
        isAcknowledged: 0,
      );
      expect(alarm.isUnread, isTrue);

      const status = DeviceStatusEntity(
        phoneNo: '9876543210',
        mainsPower: 'OK',
        solarPower: 'OK',
        battery: '12.4V',
        signal: '4G',
        systemStatus: 'ARM',
        wiredStatus: 'OK',
        rfStatus: 'OK',
        wiredAlarm: 'NONE',
        rfAlarm: 'NONE',
        extAlarm: 'NONE',
        receivedAt: '2026-09-21',
      );
      expect(status.isMainsOk, isTrue);
      expect(status.isArmed, isTrue);

      const user = UserEntity(
        id: 1,
        name: 'Admin User',
        email: 'admin@doritech.com',
        userId: 'admin01',
        phoneNo: '9876543210',
        company: 'Doritech',
        address: 'Noida',
        password: 'pass',
      );
      expect(user.name, equals('Admin User'));

      const zone = ZoneEntity(
        siteId: 1,
        zoneIndex: 1,
        zoneName: 'Zone 1',
        zoneLabel: 'Front Door',
      );
      expect(zone.isActive, isTrue);

      const panelUser = PanelUserEntity(
        panelSimNumber: '9876543210',
        name: 'Security Officer',
        phoneNo: '9123456780',
        createdAt: '2026-09-21',
      );
      expect(panelUser.userType, equals('Master'));

      const command = CommandLogEntity(
        phoneNo: '9876543210',
        command: '*1234*00*ARM#',
        sentAt: '2026-09-21',
        status: 'SENT',
      );
      expect(command.command, contains('ARM'));
    });

    test('Verify Site Clean Architecture UseCase Flow', () async {
      final fakeRepo = FakeSiteRepository();
      final useCase = GetSitesUseCase(fakeRepo);

      expect(await useCase.call(), isEmpty);

      await fakeRepo.addSite(
        const SiteEntity(
          id: 1,
          siteName: 'HQ Panel',
          address: 'Delhi',
          panelType: 'DI-CQUR',
          panelModel: '16-Zone',
          panelUserID: '01',
          simNumber: '9999999999',
          smsProtocolType: 'None',
          panelPin: '1234',
          timeZone: 'UTC+5:30',
          businessHours: '24/7',
          contactPersonDetails: 'Officer',
          numberOfZone: '16',
          createdAt: '2026-09-21',
        ),
      );

      final sites = await useCase.call();
      expect(sites.length, equals(1));
      expect(sites.first.siteName, equals('HQ Panel'));
    });

    test('Verify Alarm Clean Architecture UseCase Flow', () async {
      final fakeRepo = FakeAlarmRepository();
      final useCase = GetAlarmsUseCase(fakeRepo);

      expect(await useCase.call(), isEmpty);

      await fakeRepo.insertAlert(
        AlarmEntity(
          id: 1,
          phoneNumber: '9876543210',
          alertType: 'FIRE',
          dateTime: DateTime.now(),
          operator: 'Jio',
          eventType: 'FIRE_ALARM',
          message: 'Fire sensor triggered',
        ),
      );

      final alarms = await useCase.call();
      expect(alarms.length, equals(1));
      expect(alarms.first.eventType, equals('FIRE_ALARM'));
    });

    test('Verify Control Clean Architecture UseCase Flow', () async {
      final fakeRepo = FakeControlRepository();
      final useCase = SendArmCommandUseCase(fakeRepo);

      final success = await useCase.call(
        phoneNo: '9876543210',
        panelPin: '1234',
        panelUserId: '01',
      );
      expect(success, isTrue);
      expect(fakeRepo.sentCommands.first, equals('ARM:9876543210'));
    });

    test('Verify User Clean Architecture UseCase Flow', () async {
      final fakeRepo = FakeUserRepository();
      final useCase = GetUserUseCase(fakeRepo);

      expect(await useCase.call(), isNull);

      await fakeRepo.insertUser(
        const UserEntity(
          id: 1,
          name: 'Supervisor',
          email: 'super@doritech.com',
          userId: 'sup01',
          phoneNo: '9876543210',
          company: 'Doritech',
          address: 'Noida',
          password: 'pass',
        ),
      );

      final user = await useCase.call(1);
      expect(user, isNotNull);
      expect(user!.name, equals('Supervisor'));
    });

    test('Verify Zone Clean Architecture UseCase Flow', () async {
      final fakeRepo = FakeZoneRepository();
      fakeRepo.zones.add(
        const ZoneEntity(
          siteId: 10,
          zoneIndex: 2,
          zoneName: 'Back Entrance',
          zoneLabel: 'Zone 2',
        ),
      );

      final useCase = GetZonesUseCase(fakeRepo);
      final zones = await useCase.call(10);
      expect(zones.length, equals(1));
      expect(zones.first.zoneName, equals('Back Entrance'));
    });

    test('Verify Panel User Clean Architecture UseCase Flow', () async {
      final fakeRepo = FakePanelUserRepository();
      fakeRepo.panelUsers.add(
        const PanelUserEntity(
          panelSimNumber: '9998887770',
          name: 'Operator 1',
          phoneNo: '9111111111',
          createdAt: '2026-09-21',
        ),
      );

      final useCase = GetPanelUsersUseCase(fakeRepo);
      final users = await useCase.call('9998887770');
      expect(users.length, equals(1));
      expect(users.first.name, equals('Operator 1'));
    });
  });
}
