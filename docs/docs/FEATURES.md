# SYSTEM FEATURES SPECIFICATION
## Project Name: DI-CQUR (Offline Alarm Panel Control via SMS)
**Document Version:** 1.0.0  
**Date:** September 2026  
**Status:** Feature Specification  

---

## 1. Feature Architecture Overview

The DI-CQUR system architecture is categorized into 10 distinct, loosely-coupled feature modules designed around an offline, SMS-driven hardware interaction model:

```
┌────────────────────────────────────────────────────────────────────────┐
│                               DI-CQUR                                  │
├───────────────────┬────────────────────┬───────────────────────────────┤
│ 1. Security &     │ 2. Multi-Site      │ 3. Control Operations         │
│    Authentication │    Management      │    (Arm/Disarm/Panic/Reset)   │
├───────────────────┼────────────────────┼───────────────────────────────┤
│ 4. Telemetry &    │ 5. Real-Time Alarm │ 6. Zone Configuration         │
│    Diagnostics    │    Engine          │    (Wired & RF Zones)         │
├───────────────────┼────────────────────┼───────────────────────────────┤
│ 7. Panel Users    │ 8. Advanced Panel  │ 9. Audit Trail &              │
│    (USP Directory)│    Settings        │    Command Logs               │
├───────────────────┴────────────────────┴───────────────────────────────┤
│ 10. Device Preferences, Dual-SIM Management & Custom Themes            │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Detailed Feature Catalog

### Feature Module 1: Authentication & Access Control (AUTH)

#### FEAT-AUTH-01: App Passcode Creation & Verification
- **Description**: 4-digit numerical master passcode to unlock application and authenticate high-risk operations.
- **Components**: `PasscodeScreen`, `AuthGatewayScreen`, `AuthDbService`.
- **Functionality**:
  - First app launch requires entering and confirming a 4-digit PIN.
  - Subsequent app unlocks require entering this PIN.
  - Supports keypad scramble / custom numerical pad with haptic feedback.
  - Provides option to update passcode within Settings with old PIN verification.

#### FEAT-AUTH-02: Biometric Authentication (Fingerprint / Face Unlock)
- **Description**: Hardware-level biometric authentication integrated via `local_auth`.
- **Components**: `BiometricAuthentication`, `BiometricHelper`.
- **Functionality**:
  - Automatically queries device capabilities (Fingerprint, Face Unlock, Biometric Strong).
  - Allows toggling biometric authentication ON/OFF in Settings.
  - If biometrics fail or are cancelled, gracefully falls back to 4-digit Passcode.

#### FEAT-AUTH-03: Action Gatekeeping (Auth Gateway)
- **Description**: A reusable security interceptor (`AuthGatewayScreen`) invoked prior to executing sensitive actions.
- **Gated Actions**:
  - Arming / Disarming a site.
  - Toggling Silent Mode / Hooter.
  - Editing or deleting a Site.
  - Modifying Panel PIN or Protection Mode.
  - Changing local app passcode.

---

### Feature Module 2: Multi-Site Management (SITE)

#### FEAT-SITE-01: Site Registration & Validation
- **Description**: Onboard physical Doritech alarm panels into local database.
- **Components**: `AddDeviceForm`, `SiteCubit`, `SiteRepository`, `SiteMasterModel`.
- **Fields Collected**:
  - `Site Name` (e.g. "Main Data Center", "Warehouse 2")
  - `Site Address` (Physical location text)
  - `SIM Phone Number` (GSM phone number of SIM card inside panel)
  - `Panel Type` & `Panel Model` (e.g., DI-CQUR 16, Hybrid GSM)
  - `Panel User ID` (1-2 digits, for ID-Passcode mode)
  - `Panel PIN` (4 digits, hardware master PIN)
  - `SMS Protocol Type` (`None`, `Passcode`, `ID-Passcode`)
  - `Zone Count` (Number of installed zones, e.g., 8, 16, 32)
  - `Business Hours` & `Time Zone`
  - `Contact Person Details` (Name, Phone)
  - `GPS Coordinates` (Latitude, Longitude)

#### FEAT-SITE-02: Site Enabling & Disabling
- **Description**: Ability to temporarily pause monitoring for specific panels.
- **Functionality**:
  - Active sites appear on main dashboard with full control cards.
  - Disabled sites move to the "Disabled Devices" section.
  - Inactive sites ignore all incoming SMS from that phone number, preventing accidental alerts or logs.

#### FEAT-SITE-03: Site Modification & Deletion
- **Description**: Edit site parameters or completely purge a panel from local storage.
- **Functionality**:
  - Edit mode pre-fills all fields and updates `site_master`.
  - Delete requires two confirmation steps: Confirmation dialog + Auth Gateway (Biometric/PIN).
  - Deletion cascades: deletes associated `device_status`, `zone_master`, `zone_property_config`, and `panel_users`.

---

### Feature Module 3: Control Operations Panel (CTRL)

#### FEAT-CTRL-01: System Arming (Total, Wired, RF)
- **Description**: Command the alarm panel to enter Armed surveillance mode.
- **Components**: `ControlScreen`, `ControlCubit`, `DeviceControl`.
- **Command Syntax**:
  - None Mode: `ARM`
  - Passcode Mode: `<PIN> ARM`
  - ID-Passcode Mode: `<USER_ID><PIN> ARM`
- **State Machine**:
  1. User triggers toggle -> Auth Gateway validates user.
  2. UI enters `isArmingDisarming = true` optimistic loader.
  3. SMS dispatched via `SimSmsService`.
  4. 90-second timeout timer starts.
  5. Upon panel SMS containing `ARMED`, state updates to Armed and loader stops.
  6. If 90s expires without response, UI transitions to `armingDisarmingFailed = true`.

#### FEAT-CTRL-02: System Disarming (Total, Wired, RF)
- **Description**: Command the alarm panel to Disarm, suppressing intruder sirens.
- **Command Syntax**: `DISARM` (prefixed according to protection mode).
- **State Machine**: Identical optimistic loading and 90s timeout logic as Arming.

#### FEAT-CTRL-03: Hold-to-Activate Emergency Panic (3 Seconds)
- **Description**: Instant emergency alarm trigger sent to panel and monitoring contacts.
- **Components**: `HoldActionButton`, `_panicController`.
- **Functionality**:
  - Prevents accidental taps through a continuous 3-second long press.
  - Displays circular sweep animation and haptic vibration ticking during hold.
  - Dispatches `PANIC` SMS command immediately upon 3.0s completion.

#### FEAT-CTRL-04: Hold-to-Activate System Reset (3 Seconds)
- **Description**: Silences active panel siren, clears tripped alarm memory, and silences mobile audio siren.
- **Functionality**:
  - 3-second hold gesture with visual progress feedback.
  - Dispatches `RESET` SMS command.
  - Invokes `NativeAlarmService.stopActiveAlarm()` to immediately kill local phone siren.

#### FEAT-CTRL-05: Silent Mode / Hooter Suppression Toggle
- **Description**: Enable or disable audible siren sound on the physical panel during alarm triggers.
- **Command Syntax**: `SILENT 1` (Silent Mode Enabled / Hooter Muted) or `SILENT 0` (Audible Hooter Enabled).
- **State Machine**: Protected by Auth Gateway; tracks 90-second pending timer with dedicated retry state.

---

### Feature Module 4: Device Health & Hardware Diagnostics (HLTH)

#### FEAT-HLTH-01: On-Demand Status Query
- **Description**: User triggers a query to inspect live panel hardware sensors.
- **Command Syntax**: `STATUS` (prefixed according to protection mode).
- **Logged as**: Non-action command in `command_log`.

#### FEAT-HLTH-02: Telemetry Response Parser
- **Description**: Parses multi-line unstructured SMS telemetry into structured `DeviceStatus` models.
- **Extracted Fields**:
  - `Mains Power`: Parsed for `OK`, `FAIL`, or `AVAILABLE`.
  - `Solar Power`: Parsed for solar panel voltage/presence.
  - `Battery`: Parsed for `NORMAL` vs `LOW` (indicates urgent DC battery backup depletion).
  - `Signal`: GSM signal bar index (1 to 5) or CSQ value (0 to 31).
  - `System`: `ARMED` vs `DISARMED`.
  - `Wired Status` / `RF Status`: Zone status summary.
  - `Wired Alarm` / `RF Alarm` / `Ext Alarm`: Active alarm loop breach details.

#### FEAT-HLTH-03: Health Priority Categorization
- **Description**: Dynamically sorts sites in the Health Screen by severity:
  - **Priority 0 (Critical)**: Battery is LOW.
  - **Priority 1 (Moderate)**: AC Mains Power is DOWN/FAILED.
  - **Priority 2 (Normal)**: Mains OK, Battery NORMAL, Signal acceptable.

---

### Feature Module 5: Real-Time Alarm & Emergency Alerting Engine (ALRM)

#### FEAT-ALRM-01: SMS Alarm Detection & Category Router
- **Description**: Background & foreground parser matching incoming SMS with `DIGITALS ALERT:`.
- **Components**: `SmsService`, `sms_router.dart`, `sms_detectore.dart`, `AlarmControl`.
- **Categorization Logic**:
  - Health: Contains `MAINS`, `BATTERY`, `SIGNAL`, `VOLT`.
  - Panel User: Matches `USP` pattern.
  - System Status: Contains `ARMED` or `DISARMED` (without `ALARM`).
  - Configuration: Matches keywords like `PASSCODE CHANGED`, `ZONE LABEL CHANGED`, `DELAY TIME CHANGED`.
  - Alarm Events: Contains `ALARM` or `RESET`.

#### FEAT-ALRM-02: Native Audio Siren & Vibration Playback
- **Description**: High-intensity siren playback through device media & alarm audio streams.
- **Components**: `AlarmSoundService`, `NativeAlarmService`, `alarm_vibration_ring.dart`.
- **Functionality**:
  - Sounds dedicated siren audio in loop even if phone is in vibration or Do-Not-Disturb mode.
  - Vibrates phone in SOS / aggressive pulsation pattern.
  - Continues until user acknowledges the alert or performs System Reset.

#### FEAT-ALRM-03: Full-Screen Lockscreen Alert Intent
- **Description**: Wakes up locked phone screen and renders emergency alert over lock screen.
- **Components**: `LockScreenAlertActivity` (Android native), `NotificationService`.
- **Functionality**:
  - Uses Android `USE_FULL_SCREEN_INTENT`.
  - Displays breaching Site Name, Breached Zone Number, Event Type (e.g. "Zone 03 Intrusion"), and Timestamp.
  - Provides quick action buttons: "Acknowledge" and "Reset Panel".

#### FEAT-ALRM-04: Alert History & Acknowledgment Logging
- **Description**: Persistent alarm event log in `alarm_trigger` table.
- **Components**: `AlarmsScreen`, `AlertsCardView`, `AlarmCubit`.
- **Functionality**:
  - Lists all past alerts grouped chronologically.
  - Displays acknowledgment status (Acknowledged vs Unacknowledged).
  - Allows clearing or filtering alert history.

---

### Feature Module 6: Zone Master & Property Configuration (ZONE)

#### FEAT-ZONE-01: Zone Label Customization
- **Description**: Assign intuitive human-readable names to wired and wireless sensor zones (e.g., "Front Door PIR", "Server Room Smoke").
- **Command Syntax**: `LABEL <zoneIndex>,<label>` (e.g., `LABEL 1,Front Door`).
- **Functionality**: Updates `zone_master` SQLite record upon panel SMS confirmation.

#### FEAT-ZONE-02: Zone Mode & Property Setup
- **Description**: Configure loop operation modes for each individual zone.
- **Components**: `ZonePropertyConfigModel`, `ZonePropertyConfigRepo`, `zone_property_config.dart`.
- **Supported Modes**:
  1. `Mode 1: Instant Zone` (Triggers alarm immediately when armed).
  2. `Mode 2: Delayed Zone` (Follows Entry/Exit delay times).
  3. `Mode 3: 24-Hour Fire Zone` (Active 24/7 regardless of Arm/Disarm status).
  4. `Mode 4: Auto Configuration` (Self-learning loop).
  5. `Mode 5: Tilt Sensor Zone` (For shutter/garage doors).
  6. `Mode 6: Vibration Sensor Zone` (For wall/glass cutting sensors).
  7. `Mode 7: Combined Tilt + Vibration Zone`.
  8. `Mode 8: Switch Mode Zone` (Keyswitch / momentary control).
  9. `Mode 9: Hooter Output Zone`.
  10. `Mode 0: Zone Disabled` (Bypassed).

#### FEAT-ZONE-03: Zone Enable / Disable (Bypass)
- **Description**: Selectively bypass faulty or maintenance zones without disarming the entire site.
- **Functionality**:
  - Checkbox / switch per zone.
  - Automatically sends bypass command and updates `is_active` flag in `zone_master`.

---

### Feature Module 7: Panel User Directory (USP) (PUSR)

#### FEAT-PUSR-01: 50-Slot User Directory
- **Description**: Store up to 50 authorized panel users (slots 00 to 49) who receive SMS/calls from panel upon alarm.
- **Components**: `PanelUserCubit`, `PanelUserRepository`, `PanelUserModel`, `ShowPanelUserList`.
- **Fields**: Slot Index, Name, Phone Number, User Type Index (Admin, User, etc.), Receiver Group (0 to 9).

#### FEAT-PUSR-02: Paginated USP SMS Sync (5 Users / Packet)
- **Description**: Encodes user batches into standard hardware packet format:
  `USP <windowCode>,<name>,<phone>,<type>,<group>%...`
- **Functionality**:
  - Window Code 00 maps to users 00-04.
  - Window Code 05 maps to users 05-09.
  - Tracks packet delivery through `panel_user_code_window_map`.
  - Auto-highlights updated user slots in UI with timestamp.

#### FEAT-PUSR-03: Bulk Query Test USP
- **Description**: Sends sequential query commands (`TEST USP 00` to `TEST USP 45`) to fetch all current panel users from hardware into local SQLite.

---

### Feature Module 8: Advanced Panel Configuration (CFG)

#### FEAT-CFG-01: Time & Clock Synchronization
- **Description**: Synchronize panel onboard Real-Time Clock (RTC) with smartphone time.
- **Command Syntax**: `Time DD/MM/YY,HH:MM:SS`
- **Component**: `SyncTimeCubit`, `SyncTimeScreen`.

#### FEAT-CFG-02: Entry & Exit Delay Times
- **Description**: Configure delay period in seconds for entry/exit doors to prevent false alarms.
- **Command Syntax**: `DELAY <seconds>` (e.g., `DELAY 30`).
- **Component**: `SetDelayTimeScreen`.

#### FEAT-CFG-03: Alarm Siren Duration
- **Description**: Configure how long physical hooters sound before auto-cutoff.
- **Command Syntax**: `ALARM <seconds>` (e.g., `ALARM 180`).
- **Component**: `SetAlarmTimeScreen`.

#### FEAT-CFG-04: Dial Retry Count
- **Description**: Number of times panel re-dials emergency contacts if initial call is unanswered.
- **Command Syntax**: `RETRY <count>` (e.g., `RETRY 3`).

#### FEAT-CFG-05: Protection Mode Switching
- **Description**: Upgrade or downgrade panel security protocol (`None`, `Passcode`, `ID-Passcode`).
- **Command Syntax**: `MODE <modeCode>`.

#### FEAT-CFG-06: Panel PIN Change
- **Description**: Update the 4-digit hardware master PIN stored on the panel.
- **Command Syntax**: `PASS <newPin>`.

---

### Feature Module 9: Audit Trail, Command Logs & Reporting (LOG)

#### FEAT-LOG-01: Raw SMS Command Log
- **Description**: Technical log recording all raw SMS sent and received.
- **Components**: `CommandLogCubit`, `CommandLogScreen`, `command_log` table.
- **Status Types**: `SEND`, `Received`, `SKIPPED: no permission`, `IGNORED`.

#### FEAT-LOG-02: Business Audit Log
- **Description**: User-centric audit trail recording high-level operational events.
- **Components**: `AuditLogCubit`, `AuditLogsPage`, `audit_logs` table.
- **Attributes**: Timestamp, Site Name, Operator Name, SMS Command Text, SMS Response Text, Action Type (SMS, Command, Update, Delete), Status (Success, Failed, Pending), Remark.

#### FEAT-LOG-03: PDF Export & Sharing
- **Description**: Generate formatted PDF reports of audit trails filtered by date range and site for compliance and incident investigations.
- **Component**: `PdfPrintingService`.

---

### Feature Module 10: Preferences, Dual-SIM & Theming (PREF)

#### FEAT-PREF-01: Dual-SIM Detection & Subscription Routing
- **Description**: Native Android SIM detection via `MethodChannel('sim_sms_channel')`.
- **Components**: `SimSmsService`, `SimDetailCubit`, `SimSelectionSheet`.
- **Functionality**:
  - Detects Carrier Name, Slot Index, and Subscription ID for each installed SIM card.
  - Prompts user to designate which SIM is used for alarm panel communication.
  - Routes outgoing SMS explicitly via the selected `subId`.

#### FEAT-PREF-02: Visual Theme System
- **Description**: Support for Light, Dark, and System-controlled themes.
- **Component**: `ThemeCubit`, `AppTheme`.
- **Styling**: Sleek slate/dark mode with luminous security status accents (emerald green for secure/armed, crimson red for alarm/breach, amber orange for warnings/moderate, cobalt blue for info).

---

## 3. Role-Based Feature Permission Matrix

| Feature / Capability | Administrator | Security Installer | Site Supervisor / User |
| :--- | :---: | :---: | :---: |
| **View Dashboard & Site Status** | Yes | Yes | Yes |
| **Arm / Disarm Sites** | Yes | Yes | Yes |
| **Trigger Emergency Panic / Reset** | Yes | Yes | Yes |
| **View Alarm Alerts & Acknowledge** | Yes | Yes | Yes |
| **Inspect Device Health** | Yes | Yes | Yes |
| **Add / Edit / Delete Sites** | Yes | Yes | No (View Only) |
| **Configure Zone Labels & Modes** | Yes | Yes | No (Hidden) |
| **Configure Panel Users (USP)** | Yes | Yes | No (Hidden) |
| **Change Protection Mode / Panel PIN** | Yes | No | No (Hidden) |
| **Change Siren Delay / Duration** | Yes | Yes | No (Hidden) |
| **Change Dial Retry Count** | Yes | Yes | No (Hidden) |
| **Inspect Command & Audit Logs** | Yes | Yes | Yes |
| **Export Audit Logs to PDF** | Yes | No | No |
| **Configure App Passcode & Biometrics**| Yes | Yes | Yes (Local) |
