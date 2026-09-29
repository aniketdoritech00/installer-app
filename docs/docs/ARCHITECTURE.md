# SYSTEM ARCHITECTURE SPECIFICATION
## Project Name: DI-CQUR (Offline Alarm Panel Control via SMS)
**Document Version:** 1.0.0  
**Date:** September 2026  
**Status:** Architecture Blueprint  

---

## 1. Architectural Pattern & Layered Design

DI-CQUR follows a structured **Clean Layered Architecture** combined with the **BLoC (Business Logic Component) / Cubit Pattern** for predictable unidirectional state flow. 

```
┌────────────────────────────────────────────────────────────────────────┐
│                        PRESENTATION LAYER                              │
│   Flutter Widgets, Views, Screens, Bottom Sheets, Animation Controllers│
└───────────────────────────────────┬────────────────────────────────────┘
                                    │ Events & UI Triggers
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                     STATE MANAGEMENT LAYER (BLoC / Cubit)              │
│   ControlCubit, AlarmCubit, SiteCubit, ZoneCubit, PanelUserCubit       │
└───────────────────┬───────────────────────────────┬────────────────────┘
                    │                               │
       State Updates│                   Calls Repos │ & Services
                    ▼                               ▼
┌───────────────────────────────────────┐ ┌──────────────────────────────┐
│       SERVICE / NATIVE OS LAYER       │ │      REPOSITORY LAYER        │
│ - SimSmsService (sim_sms_channel)     │ │ - SiteRepository             │
│ - SmsService (Telephony Receiver)     │ │ - AlarmRepository            │
│ - AlarmSoundService (Audio/Vibrate)   │ │ - DeviceStatusRepository     │
│ - LockScreenAlertActivity (Native OS) │ │ - PanelUserRepository       │
└───────────────────────────────────────┘ └──────────────┬───────────────┘
                                                         │
                                                         ▼
┌────────────────────────────────────────────────────────────────────────┐
│                        DATA PERSISTENCE LAYER                          │
│   - AppDatabase (SQLite Engine via sqflite v16)                        │
│   - AppPreferences (SharedPreferences Key-Value Store)                 │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Presentation Layer Components

### 2.1 Navigation & Screen Graph
The screens layer centers around `MainScreen`, maintaining a 4-tab docked bottom navigation bar:
- **Tab 0: Devices (`DevicesScreen`)**: Primary site catalog, active arm/disarm states, site CRUD.
- **Tab 1: Alarms (`AlarmsScreen`)**: Unread emergency alerts, breach history, alert acknowledgment.
- **Tab 2: Health (`HealthScreen`)**: Diagnostic health cards sorted by battery/power severity.
- **Tab 3: Settings (`Settings`)**: User profile, site configuration hub, security options.

### 2.2 Reusable Atomic Widgets
- `CustomScaffold`: Standardized container providing responsive padding, custom app bars, and back-button behavior.
- `CustomBottomNavigationBar`: Animated navigation bar supporting unread alert badge indicators.
- `DeviceCardView`: Card representing an individual panel with real-time status pills and quick switches.
- `HoldActionButton`: Touch-and-hold button with circular sweep animation and haptic vibration feedback for 3-second Panic and Reset actions.
- `AuthGatewayScreen`: Security interceptor rendering biometric hardware prompt or 4-digit PIN numpad.

---

## 3. State Management Layer (BLoC / Cubit)

All business logic and UI states are managed via `flutter_bloc` Cubits instantiated at the root of the widget tree in `main.dart`:

| Cubit Name | Primary Responsibilities | Core State Model |
| :--- | :--- | :--- |
| **`ControlCubit`** | Dispatches Arm/Disarm/Panic/Reset/Silent commands; manages 90-second timeout timers and retry states. | `ControlState` (Arming flags, loader status, active phone) |
| **`AlarmCubit`** | Loads active breach alerts, acknowledges alarms, and halts mobile siren sound. | `AlarmState` (List of `DigitalAlertModel`, loading status) |
| **`DeviceStatusCubit`** | Loads diagnostic health snapshots (Mains, Battery, GSM signal) for all sites. | `DeviceStatusState` (Map of site statuses) |
| **`SiteCubit`** | CRUD operations on `site_master`; toggles site active/disabled status. | `SiteState` (`SiteInitial`, `SiteLoading`, `SiteLoaded`, `SiteError`) |
| **`ZoneCubit`** | Fetches zone labels and properties; updates zone names and bypass states. | `ZoneState` (`ZoneInitial`, `ZoneLoading`, `ZoneLoaded`, `ZoneError`) |
| **`PanelUserCubit`** | Fetches and programs 50 user phone slots; encodes USP window packets. | `PanelUserState` (`PanelUserLoaded`, window mapping flags) |
| **`SimDetailCubit`** | Detects installed physical SIM cards; manages active subscription ID. | `SimDetailState` (List of `SimInfoModel`, selected SIM) |
| **`ThemeCubit`** | Toggles Light, Dark, and System theme modes. | `ThemeMode` (`light`, `dark`, `system`) |

---

## 4. Background Processing & Native Execution Engine

Because alarm panel alerts must be intercepted even when the smartphone is locked or the app is killed, DI-CQUR implements a specialized Android background execution architecture:

```mermaid
sequenceDiagram
    participant Panel as Doritech GSM Panel
    participant Carrier as Cellular Carrier
    participant OS as Android OS Telephony
    participant BgReceiver as SmsBackgroundHelper
    participant DB as SQLite AppDatabase
    participant Native as LockScreenAlertActivity
    participant Audio as AlarmSoundService

    Panel->>Carrier: Transmits SMS: "DIGITALS ALERT: Zone 03 Intrusion"
    Carrier->>OS: Delivers SMS PDU to Android Device
    OS->>BgReceiver: Invokes onBackgroundMessage Receiver
    Note over BgReceiver: Runs in background isolate
    BgReceiver->>DB: Saves raw alert to alarm_trigger table
    BgReceiver->>Audio: Starts siren audio playback & continuous vibration
    BgReceiver->>Native: Fires FullScreenIntent Notification
    Native->>OS: Wakes screen over lock screen (WakeLock)
    Native-->>Panel: Displays Urgent Intrusion Modal
```

### 4.1 Android Native Method Channels
1. **`sim_sms_channel`**:
   - `getSimList`: Queries `SubscriptionManager` for active SIMs and subscription IDs.
   - `sendSms`: Dispatches SMS via `SmsManager.getSmsManagerForSubscriptionId(subId)`.
   - `onSmsStatus`: Broadcast listener intercepting `ACTION_SMS_SENT` and `ACTION_SMS_DELIVERED`.
2. **`alert_channel`**:
   - `getInitialAlert`: Reads initial alert payload passed to `MainActivity` during cold start intent.

### 4.2 Lifecycle Observer & State Recovery (`WidgetsBindingObserver`)
When the app transitions from background to foreground (`AppLifecycleState.resumed`), `_refreshAllData()` triggers a global refresh:
1. Reloads `AppPreferences` to capture background isolate changes.
2. Refreshes `DeviceStatusCubit` and `AlarmCubit`.
3. Refreshes active `ControlScreen` and `ZoneCubit` if open.
4. Checks sync statuses across all panels.

---

## 5. Repository & Data Persistence Layer

### 5.1 Repository Pattern
Repositories isolate database tables from Cubits, providing clean CRUD APIs and converting database Maps into strongly-typed domain models:
- `SiteRepository`: Manages `site_master`.
- `AlarmRepository`: Manages `alarm_trigger`.
- `DeviceStatusRepository`: Manages `device_status`.
- `PanelUserRepository`: Manages `panel_users` and slot queries.
- `PanelCodeWindowRepository`: Manages `panel_user_code_window_map`.
- `ZoneService` / `ZoneLabelRepository`: Manages `zone_master`.
- `ZonePropertyConfigRepo`: Manages `zone_property_config`.
- `CommandLogRepository`: Manages `command_log` and `action_log`.
- `AuditLogRepository`: Manages `audit_logs`.

### 5.2 Key-Value Store (`AppPreferences`)
Used for rapid synchronous/cached state retrieval:
- Active SIM subscription ID (`selectedSubId`).
- Arming/Disarming pending flags (`armDisarmPending_<phone>`).
- 90s timer start timestamps (`armDisarmStartTime_<phone>`).
- Silent mode status cache (`isSilentMode_<phone>`).
- System status cache (`system_status_<phone>`).

---

## 6. Error Boundaries & Crash Resilience

1. **Background Isolate Isolation**: The background SMS handler catches all exceptions internally, guaranteeing that a malformed SMS will never crash the Android system broadcast pipeline.
2. **SQLite PRAGMA foreign_keys**: Enforces referential integrity; invalid site IDs cannot be written to child tables.
3. **Optimistic State Auto-Recovery**: If a command SMS is dropped by the carrier network, the 90-second timeout automatically resets UI loaders, preventing infinite progress bars.
4. **AppBlocObserver**: Logs all state changes, transitions, and unhandled BLoC errors to debug console for troubleshooting.
