# DI-CQUR MASTER SYSTEM & OPERATIONAL WORKFLOW
## Clean Architecture, GoRouter, Dependency Injection, Cubit & Killed-State Background Persistence
**Document Version:** 2.1.0  
**Date:** September 2026  
**Status:** Approved Architecture & Operational Blueprint  

---

## 1. Enterprise Architecture Blueprint

The application is structured according to **Feature-First Clean Architecture**, ensuring high testability, loose coupling, and maintainability.

```
┌────────────────────────────────────────────────────────────────────────┐
│                          PRESENTATION LAYER                            │
│  - GoRouter Declarative Routing (StatefulShellRoute for 4 Tabs)        │
│  - Cubits (ControlCubit, AlarmCubit, SiteCubit, ZoneCubit, etc.)       │
│  - UI Views, Modals, 3s HoldActionButtons, Shimmers                    │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │ Calls UseCases / Repositories
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                            DOMAIN LAYER                                │
│  - Business Entities (Site, Zone, Alert, PanelUser, DeviceStatus)      │
│  - Repository Interfaces (Contracts)                                   │
│  - Domain Value Objects (SmsCategory, ProtectionMode, LoopMode)        │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │ Implemented by Data Layer
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                             DATA LAYER                                 │
│  - Repository Implementations (SiteRepoImpl, AlarmRepoImpl, etc.)      │
│  - Data Sources: SQLite DB (v16), AppPreferences, Native Channels      │
│  - DTO Models with fromMap/toMap & JSON Serialization                  │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
       ┌────────────────────────────┴────────────────────────────┐
       ▼                                                         ▼
┌───────────────────────────────────────┐ ┌──────────────────────────────┐
│            CORE INFRASTRUCTURE        │ │       NATIVE OS LAYER        │
│ - Dependency Injection (get_it)       │ │ - sim_sms_channel (Dual SIM) │
│ - SMS Protocol & Grammar Engine       │ │ - alert_channel (Cold Start) │
│ - Native Audio Siren & SOS Vibrator   │ │ - LockScreenAlertActivity    │
│ - Global AppBlocObserver & Error Log  │ │ - StoreChecker (AppOps API)  │
│ - Background-to-Foreground Sync Engine│ │ - Native SQLite DB Writer    │
└───────────────────────────────────────┘ └──────────────────────────────┘
```

---

## 2. Maintainable Feature-First Directory Structure

```
lib/
├── app.dart                             # MaterialApp.router with GoRouter & ThemeBuilder
├── main.dart                            # bootstrap, runZonedGuarded, DI init
│
├── core/                                # Shared Core Layer
│   ├── di/
│   │   └── injection_container.dart     # GetIt Service Locator setup
│   ├── router/
│   │   ├── app_router.dart              # GoRouter config with ShellRoute & redirect guards
│   │   └── route_names.dart             # Type-safe route paths & names
│   ├── theme/
│   │   ├── app_theme.dart               # Dark/Light Material 3 themes
│   │   └── app_colors.dart              # Status tokens (Secure, Warning, Critical, Reset)
│   ├── database/
│   │   ├── app_database.dart            # SQLite v16 migrations & engine
│   │   └── tables/                      # Raw SQL schema contracts
│   ├── protocol/
│   │   ├── sms_command_builder.dart     # None, Passcode, ID-Passcode prefixer
│   │   ├── sms_category_router.dart     # DIGITALS ALERT: category detector
│   │   └── sms_telemetry_parser.dart    # Unstructured SMS to model parser
│   ├── native/
│   │   ├── sim_sms_channel.dart         # sim_sms_channel platform interface
│   │   ├── alert_channel.dart           # alert_channel platform interface
│   │   └── store_checker_channel.dart   # StoreChecker / PermissionUtils interface
│   ├── sync/
│   │   └── foreground_sync_observer.dart# Lifecycle observer triggering Cubit reconciliations
│   ├── services/
│   │   ├── alarm_sound_service.dart     # USAGE_ALARM looping audio
│   │   ├── vibration_service.dart       # SOS haptic vibration
│   │   └── pdf_export_service.dart      # Audit trail PDF report generator
│   └── widgets/                         # Reusable atomic UI components
│       ├── custom_scaffold.dart
│       ├── hold_action_button.dart      # 3.0-second sweep button
│       └── app_confirmation_popup.dart
│
└── features/                            # Domain Features (Presentation, Domain, Data)
    ├── auth/                            # Passcode, Biometrics, Session Auto-Lock
    │   ├── data/ (datasources, auth_repo_impl.dart)
    │   ├── domain/ (auth_repository.dart)
    │   └── screens/ (auth_cubit.dart, passcode_screen.dart, auth_gateway.dart)
    ├── navigation/                      # Shell Navigation Hub (MainScreen)
    │   └── screens/ (main_screen.dart, custom_bottom_navigation_bar.dart)
    ├── devices/                         # Site Management & Onboarding
    │   ├── data/ (site_repository_impl.dart, site_model.dart)
    │   ├── domain/ (site_repository.dart, site_entity.dart)
    │   └── screens/ (site_cubit.dart, devices_screen.dart, add_device_screen.dart)
    ├── control/                         # Arm/Disarm 90s State Machine, Panic, Reset
    │   ├── data/ (control_repository_impl.dart)
    │   ├── domain/ (control_repository.dart)
    │   └── screens/ (control_cubit.dart, control_screen.dart, hold_panic_widget.dart)
    ├── alarms/                          # Emergency Life-Safety Pipeline & Breach History
    │   ├── data/ (alarm_repository_impl.dart, digital_alert_model.dart)
    │   ├── domain/ (alarm_repository.dart, alert_entity.dart)
    │   └── screens/ (alarm_cubit.dart, alarms_screen.dart, alert_detail_modal.dart)
    ├── health/                          # Diagnostics, Battery, Mains, CSQ Telemetry
    │   ├── data/ (device_status_repo_impl.dart, device_status_model.dart)
    │   ├── domain/ (device_status_repository.dart)
    │   └── screens/ (device_status_cubit.dart, health_screen.dart)
    ├── zones/                           # Wired & RF Zones, Loop Modes (0-9), Bypass
    │   ├── data/ (zone_repository_impl.dart, zone_property_model.dart)
    │   ├── domain/ (zone_repository.dart)
    │   └── screens/ (zone_cubit.dart, zone_settings_screen.dart)
    ├── panel_users/                     # 50 USP Slots, 5-User Windows (00 to 45)
    │   ├── data/ (panel_user_repo_impl.dart, panel_user_model.dart)
    │   ├── domain/ (panel_user_repository.dart)
    │   └── screens/ (panel_user_cubit.dart, panel_user_screen.dart)
    ├── audit_logs/                      # Raw Command & Action Logs, Business Audit
    │   ├── data/ (audit_log_repo_impl.dart, command_log_repo_impl.dart)
    │   ├── domain/ (audit_log_repository.dart)
    │   └── screens/ (audit_log_cubit.dart, command_log_cubit.dart, audit_screen.dart)
    └── settings/                        # App Preferences, Dual-SIM Slot, Theme Mode
        ├── data/ (settings_repo_impl.dart)
        ├── domain/ (settings_repository.dart)
        └── screens/ (settings_cubit.dart, sim_detail_cubit.dart, theme_cubit.dart)
```

---

## 3. Dependency Injection Architecture (`get_it`)

DI is configured in `lib/core/di/injection_container.dart`:

```dart
final sl = GetIt.instance;

Future<void> initDependencies() async {
  // 1. External & Platform
  final prefs = await SharedPreferences.getInstance();
  sl.registerLazySingleton<SharedPreferences>(() => prefs);
  sl.registerLazySingleton<AppDatabase>(() => AppDatabase.instance);

  // 2. Native Channel Interfaces
  sl.registerLazySingleton<SimSmsChannel>(() => SimSmsChannelImpl());
  sl.registerLazySingleton<AlertChannel>(() => AlertChannelImpl());
  sl.registerLazySingleton<StoreCheckerChannel>(() => StoreCheckerChannelImpl());

  // 3. Core Services
  sl.registerLazySingleton<AlarmSoundService>(() => AlarmSoundServiceImpl());
  sl.registerLazySingleton<SmsProtocolEngine>(() => SmsProtocolEngine());
  sl.registerLazySingleton<PdfPrintingService>(() => PdfPrintingService());

  // 4. Data Sources & Repositories
  sl.registerLazySingleton<SiteRepository>(() => SiteRepositoryImpl(sl(), sl()));
  sl.registerLazySingleton<AlarmRepository>(() => AlarmRepositoryImpl(sl()));
  sl.registerLazySingleton<DeviceStatusRepository>(() => DeviceStatusRepositoryImpl(sl()));
  sl.registerLazySingleton<ZoneRepository>(() => ZoneRepositoryImpl(sl(), sl()));
  sl.registerLazySingleton<PanelUserRepository>(() => PanelUserRepositoryImpl(sl(), sl()));
  sl.registerLazySingleton<AuditLogRepository>(() => AuditLogRepositoryImpl(sl()));
  sl.registerLazySingleton<CommandLogRepository>(() => CommandLogRepositoryImpl(sl()));

  // 5. Cubits (Factory for UI screens, Singleton for global state)
  sl.registerLazySingleton<ThemeCubit>(() => ThemeCubit(sl()));
  sl.registerLazySingleton<PermissionCubit>(() => PermissionCubit(sl()));
  sl.registerLazySingleton<AlarmCubit>(() => AlarmCubit(sl(), sl()));
  sl.registerLazySingleton<DeviceStatusCubit>(() => DeviceStatusCubit(sl()));
  sl.registerLazySingleton<SiteCubit>(() => SiteCubit(sl()));
  sl.registerLazySingleton<SimDetailCubit>(() => SimDetailCubit(sl()));

  sl.registerFactory<ControlCubit>(() => ControlCubit(sl(), sl(), sl()));
  sl.registerFactory<ZoneCubit>(() => ZoneCubit(sl()));
  sl.registerFactory<PanelUserCubit>(() => PanelUserCubit(sl(), sl()));
  sl.registerFactory<AuditLogCubit>(() => AuditLogCubit(sl()));
  sl.registerFactory<CommandLogCubit>(() => CommandLogCubit(sl()));
}
```

---

## 4. Declarative Routing Architecture (`go_router`)

`GoRouter` replaces legacy `Navigator.push` with deep-linking, tab state preservation, and declarative redirect security guards:

```mermaid
flowchart TD
    AppStart([App Boot]) --> RouterInit[GoRouter Evaluates Route]
    RouterInit --> Guard1{First Launch?}
    Guard1 -- Yes --> RouteOnboarding[/onboarding]
    Guard1 -- No --> Guard2{Background > 5 mins?}
    Guard2 -- Yes --> RoutePasscode[/passcode-lock]
    Guard2 -- No --> Guard3{Cold Start Emergency Alert?}
    Guard3 -- Yes --> RouteAlertDirect[/alarms]
    Guard3 -- No --> ShellRoute[StatefulShellRoute: /dashboard]
    
    ShellRoute --> Tab0[/devices]
    ShellRoute --> Tab1[/alarms]
    ShellRoute --> Tab2[/health]
    ShellRoute --> Tab3[/settings]

    Tab0 --> SubControl[/devices/:phone/control]
    Tab0 --> SubSettings[/devices/:phone/settings]
    SubSettings --> SubZones[/devices/:phone/zones]
    SubSettings --> SubUsers[/devices/:phone/users]
```

---

## 5. APP-KILLED BACKGROUND PERSISTENCE & FOREGROUND RECONCILIATION LIFECYCLE

> [!IMPORTANT]
> This is the mission-critical life-safety data pipeline: If the smartphone app is completely terminated (Killed by OS or user swiped away), all incoming `DIGITALS ALERT:` messages are autonomously persisted into the local SQLite database by the Android native runtime, and immediately reflected across all UI Cubits upon returning to the foreground.

```mermaid
sequenceDiagram
    autonumber
    participant Panel as Doritech GSM Panel
    participant OS as Android OS Telephony
    participant Receiver as Native SmsReceiver (Kotlin)
    participant NativeDB as Native SQLite Writer
    participant SQLite as di_cqur_database.db
    participant LockScreen as LockScreenAlertActivity
    participant Flutter as Flutter App Boot / Resumed
    participant Cubits as Cubit State Layer (AlarmCubit, DeviceStatusCubit)
    participant UI as Presentation UI (AlarmsScreen, DevicesScreen)

    %% PHASE 1: APP IN KILLED STATE
    Note over Panel, LockScreen: Phase 1: Inbound Alert Received While App is KILLED
    Panel->>OS: Transmits SMS: "DIGITALS ALERT: 21.09.2026 14:30\nZone 03: BURGLARY -> Server Room Breached"
    OS->>Receiver: Wakes process & delivers SMS broadcast PDU
    Receiver->>NativeDB: Check sender against site_master (SiteLookupHelper)
    NativeDB->>SQLite: Query: SELECT site_name FROM site_master WHERE sim_number = ?
    SQLite-->>NativeDB: Match Found: "Main Server Facility" (Active Site)

    %% Direct Native Background SQLite Persistence
    Note over Receiver, SQLite: Phase 2: Direct Native SQLite Persistence (App is DEAD)
    Receiver->>NativeDB: Persist Alert Details
    NativeDB->>SQLite: INSERT INTO alarm_trigger (phone, date_time, operator, event_type, message, is_acknowledged = 0)
    NativeDB->>SQLite: INSERT INTO command_log (phone, command, sent_at, status = 'Received')
    NativeDB->>SQLite: UPDATE zone_master SET is_active = 1 WHERE site_id = ? AND zone_index = 3
    NativeDB->>SQLite: UPDATE device_status SET wired_alarm = 'Zone 03' WHERE phone_no = ?

    %% Native Emergency Alerting
    Note over Receiver, LockScreen: Phase 3: Screen Wake, USAGE_ALARM Siren & Lockscreen Activity
    Receiver->>Receiver: Acquire WakeLock (Keeps CPU awake)
    Receiver->>LockScreen: Launch LockScreenAlertActivity over Lockscreen
    LockScreen->>OS: Wake screen (setShowWhenLocked, setTurnScreenOn)
    LockScreen->>OS: Loop alert_alarm.wav (AudioAttributes.USAGE_ALARM) + Continuous SOS Vibration
    LockScreen-->>Panel: Displays Urgent Intrusion Modal on Locked Display

    %% PHASE 4: USER RETURNS TO FOREGROUND
    Note over Flutter, UI: Phase 4: User Unlocks Phone / Cold Starts App -> Foreground Reflection
    User->>Flutter: User taps Alert Notification OR launches App from Launcher
    Flutter->>Flutter: Main App Boot / didChangeAppLifecycleState(resumed)
    Flutter->>Flutter: Check coldStartAlertPayload via alert_channel (getInitialAlert)

    %% Global Cubit Reconciliation Routine
    Note over Cubits, SQLite: Phase 5: Global Cubit Reconciliation (_refreshAllData)
    Flutter->>Cubits: Trigger Global Data Refresh Routine
    Cubits->>SQLite: AlarmCubit.loadAlerts() -> Queries alarm_trigger table
    SQLite-->>Cubits: Returns Newly Persisted Unacknowledged Alert
    Cubits->>Cubits: AlarmCubit emits AlarmLoaded (New Alert + Badge Counter = 1)
    Cubits->>SQLite: DeviceStatusCubit.loadAll() -> Queries updated device_status
    SQLite-->>Cubits: Returns Latest Status Snapshot
    Cubits->>Cubits: SiteCubit.loadSites() & ZoneCubit.loadZones()

    %% UI Reflection
    Cubits-->>UI: UI Re-renders Immediately:
    Note over UI: 1. Alarms Tab displays Red Unread Badge indicator dot<br/>2. AlarmsScreen renders Breached Alert Card at top<br/>3. Breached Zone 03 highlighted in Glowing Red<br/>4. GoRouter deep links directly to Alarms Tab (/alarms)
```

### Technical Details of Killed-State Persistence:

1. **Native Android SQLite Writer (`NativeAlertStorageHelper.kt`)**:
   - Because the Flutter Dart engine is not running in memory when the app is killed, Android's `SmsReceiver` uses native Android SQLite (`android.database.sqlite.SQLiteDatabase`) to access the shared `di_cqur_database.db` file.
   - It performs an atomic write transaction:
     - **`alarm_trigger`**: Inserts phone, alert type, parsed operator (`Zone 03`), event type (`BURGLARY`), message (`Server Room Breached`), and `is_acknowledged = 0`.
     - **`command_log`**: Inserts the raw inbound message with `status = 'Received'`.
     - **`zone_master`**: Updates `is_active = 1` for the breached zone index.
     - **`device_status`**: If the incoming message is telemetry (`MAINS`, `BATTERY`, `ARMED`), updates the corresponding device status row.

2. **Cold Start & Lifecycle Resume Reconciliation Engine**:
   - Handled by `ForegroundSyncObserver` attached to `WidgetsBindingObserver`.
   - When the app is opened (`AppLifecycleState.resumed` or `main.dart` startup):
     - Calls `AppPreferences.reload()` to capture any flags updated while in background.
     - Invokes `context.read<AlarmCubit>().loadAlerts()`: This immediately queries the SQLite database, fetching the alarm that was stored by the native receiver while killed.
     - Invokes `context.read<DeviceStatusCubit>().loadAll()`: Updates health status.
     - Invokes `context.read<SiteCubit>().loadSites()`: Updates site badges.
     - Invokes `context.read<ZoneCubit>().loadZones()`: Marks breached zones in red.
     - `GoRouter` checks `getInitialAlert`: If user opened the app by tapping the alarm notification, `GoRouter.go('/alarms')` automatically deep-links to the Alarms tab.

---

## 6. End-to-End System Operational Lifecycles

### Pipeline 1: Boot, Permissions & Sideload Integrity
1. `SplashScreen` loads dependencies via `get_it`.
2. `PermissionCubit` queries `StoreCheckerChannel`. On Android 13+ (API 33+), checks `AppOpsManager` for `"android:access_restricted_settings"`. If restricted (sideloaded), prompts user with guide.
3. `GoRouter` redirects to `/passcode` or `/devices`.

### Pipeline 2: Control Operations (Arm, Disarm, Silent)
1. User action is gated by `AuthGateway`.
2. `ControlCubit` applies credential prefixing (`None`, `Passcode`, `ID-Passcode`).
3. Dispatches SMS via `SimSmsChannel` with selected `subId`.
4. Starts 90-second optimistic timer. Ignores intermediate `RESET` SMS while arming.
5. On SMS confirmation: resolves to success. On timeout: transitions to `armingDisarmingFailed = true` with Retry.

### Pipeline 3: Hold-to-Activate Emergency Actions (Panic & Reset)
1. `HoldActionButton` sweeps progress over 3.0 continuous seconds with tick haptics.
2. At 3.0s: heavy haptic feedback triggers.
3. **Panic**: sends `PANIC` SMS, writes to `audit_logs`.
4. **Reset**: invokes `AlarmSoundService.stopActiveAlarm()`, dispatches `RESET` SMS to panel.

### Pipeline 4: Real-Time Alarm Interception & Lockscreen Overlay
- If app is in foreground: `AlarmCubit` receives broadcast directly, displays emergency modal, and loops siren.
- If app is killed or locked: Follows **Section 5 (App-Killed Background Persistence Lifecycle)**.

### Pipeline 5: Telemetry Health Evaluation
1. Manual or periodic `STATUS` query.
2. Telemetry parsed into `DeviceStatus`:
   - Mains: `OK` vs `FAIL`
   - Solar: Present vs Absent
   - Battery: `NORMAL` vs `LOW`
   - Signal: CSQ value (0–31) mapped to 1–5 bars
3. Health ranking: Critical (Low Battery) -> Moderate (Mains Fail) -> Normal.

### Pipeline 6: 50-Slot Panel User (USP) Sync
1. 50 slots partitioned into 10 windows of 5 users (`00`, `05`, `10`, ... `45`).
2. Single slot edit encodes 5 users into `USP <windowCode>,<name>,<phone>,<type>,<group>%...`.
3. Dispatches SMS; panel confirmation updates `panel_users` and timestamps `panel_user_code_window_map`.
4. Bulk fetch sequences `TEST USP 00` through `TEST USP 45`.

---

## 7. Operational Responsibility & Tech Stack Summary

| Technology Area | Selected Implementation | Architectural Benefit |
| :--- | :--- | :--- |
| **State Management** | `flutter_bloc` / `Cubit` (v9) | Unidirectional, deterministic, 100% testable state machines. |
| **Routing** | `go_router` (v14) | Declarative, deep-linkable, StatefulShellRoute tab preservation, redirect guards. |
| **Dependency Injection** | `get_it` (v8) | Decoupled components, single source of truth, test mocks ready. |
| **Database** | SQLite via `sqflite` (v16) | Pure offline, relational cascading, zero cloud costs, air-gapped security. |
| **Killed-State Persistence**| Native Android SQLite + SmsReceiver | Guarantees zero alert loss even when OS terminates the app process. |
| **Foreground Reconciliation**| `ForegroundSyncObserver` + Cubits | Instantly re-reads SQLite upon app resume to display unread badges and alarms. |
| **Native Integration** | Kotlin + MethodChannels | Silent SMS per subscription ID, AppOps restricted settings, lockscreen siren overlay. |
