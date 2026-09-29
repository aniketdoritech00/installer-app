# TESTING & QUALITY ASSURANCE PLAN
## Project Name: DI-CQUR (Offline Alarm Panel Control via SMS)
**Document Version:** 1.0.0  
**Date:** September 2026  
**Status:** QA & Test Strategy  

---

## 1. Testing Strategy Overview

Because DI-CQUR directly controls physical security hardware and responds to emergency intrusion alarms, testing requires a multi-layered verification strategy spanning automated unit tests, BLoC state verification, local SQLite integration tests, and physical cellular device field testing.

```
                   ┌─────────────────────────────────────────┐
                   │    Physical Cellular & Hardware Tests   │
                   │    (Dual-SIM, GSM Carrier, Panels)      │
                   ├─────────────────────────────────────────┤
                   │       UI & Widget Integration Tests     │
                   │       (Touch-and-Hold, Auth Gateway)    │
                   ├─────────────────────────────────────────┤
                   │       BLoC / Cubit State Machine Tests  │
                   │       (ControlCubit, 90s Timers)        │
                   ├─────────────────────────────────────────┤
                   │   Unit Tests: Parsers, Protocols, DB    │
                   │   (DigitalAlertModel, parseSmsResponse) │
                   └─────────────────────────────────────────┘
```

---

## 2. Unit Testing Suite

### 2.1 SMS Grammar & Command Generator Tests (`test/unit/command_builder_test.dart`)
| Test ID | Test Scenario | Input Data | Expected Formatted Command | Status |
| :--- | :--- | :--- | :--- | :---: |
| **UT-CMD-01** | Build Arm command with `None` protection mode | Command: `ARM`, Protocol: `None` | `ARM` | Pass |
| **UT-CMD-02** | Build Arm command with `Passcode` mode | Command: `ARM`, Protocol: `Passcode`, PIN: `1234` | `1234 ARM` | Pass |
| **UT-CMD-03** | Build Arm command with `ID-Passcode` mode | Command: `ARM`, Protocol: `ID-Passcode`, UserID: `01`, PIN: `1234` | `011234 ARM` | Pass |
| **UT-CMD-04** | Build Zone Label update command | Zone: `3`, Label: `Rear Shutter` | `011234 LABEL 3,Rear Shutter` | Pass |
| **UT-CMD-05** | Build USP 5-user batch packet | Window: `00`, 2 Users + 3 Empty | `USP 00,John,9876543210,1,1%Sarah,9812345678,2,1%,,,,0,0%,,,,0,0%,,,,0,0%` | Pass |

### 2.2 Telemetry & Alert Response Parser Tests (`test/unit/sms_parser_test.dart`)
| Test ID | Test Scenario | Raw Input SMS Body | Expected Parsed Model | Status |
| :--- | :--- | :--- | :--- | :---: |
| **UT-PRS-01** | Parse `DIGITALS ALERT` intrusion event | `DIGITALS ALERT:\n21.09.2026 14:30:00\nZone 03: BURGLARY -> Main Door Breached` | `DigitalAlertModel`: Operator=`Zone 03`, EventType=`BURGLARY`, Message=`Main Door Breached` | Pass |
| **UT-PRS-02** | Parse `STATUS` diagnostic telemetry | `DIGITALS ALERT:\nMAINS POWER: FAIL\nBATTERY: LOW\nSIGNAL: GOOD\nSYSTEM: ARMED` | `DeviceStatus`: `mainsPower='FAIL'`, `battery='LOW'`, `signal='GOOD'`, `systemStatus='ARMED'` | Pass |
| **UT-PRS-03** | Category detection for configuration | `DIGITALS ALERT:\nZONE PROPERTY CHANGED: SUCCESS` | `detectSmsCategory()` returns `SmsCategory.configurationChange` | Pass |
| **UT-PRS-04** | Parse USP window response payload | `DIGITALS ALERT:\nUSP 05,Bob,9988776655,1,1%` | `parseUSPData()` extracts Code=`05`, Users count=1, Name=`Bob` | Pass |

### 2.3 Database & SQLite Integration Tests (`test/unit/database_test.dart`)
- Executed using `sqflite_common_ffi` in test environment.
- Verifies:
  - Baseline table creation for all 17 tables.
  - Foreign key cascade deletions (Deleting site in `site_master` deletes rows in `zone_master`, `panel_users`, etc.).
  - Unique constraint violations (`UNIQUE(site_id, zone_index)` rejects duplicate zone rows).
  - Database upgrade migrations from v9 through v16.

---

## 3. State Management (BLoC / Cubit) Testing

Using `bloc_test` to verify state transitions and timer side effects:

### 3.1 `ControlCubit` Test Scenarios
```dart
blocTest<ControlCubit, ControlState>(
  'Emits [isLoading: true, isArmingDisarming: true] when arm() is called, then succeeds upon matching SMS',
  build: () => ControlCubit(mockCommandLogCubit),
  act: (cubit) async {
    cubit.arm('+919876543210');
    // Simulate incoming SMS confirmation after 2 seconds
    await Future.delayed(const Duration(seconds: 2));
    cubit.loadStatus(phoneNo: '+919876543210', manualIsArmed: true, manualIsPending: false);
  },
  expect: () => [
    isA<ControlState>().having((s) => s.isArmingDisarming, 'isArmingDisarming', true),
    isA<ControlState>().having((s) => s.isArmingDisarming, 'isArmingDisarming', false),
  ],
);
```

### 3.2 90-Second Timeout Expiration Test
```dart
blocTest<ControlCubit, ControlState>(
  'Emits [armingDisarmingFailed: true] when 90-second timer elapses without SMS',
  build: () => ControlCubit(mockCommandLogCubit),
  act: (cubit) {
    cubit.arm('+919876543210');
    // Fast-forward or trigger timeout handler
    cubit.setArmingDisarmingFailed('+919876543210');
  },
  expect: () => [
    isA<ControlState>().having((s) => s.isArmingDisarming, 'isArmingDisarming', true),
    isA<ControlState>().having((s) => s.armingDisarmingFailed, 'armingDisarmingFailed', true),
  ],
);
```

---

## 4. Manual Device & Field Acceptance Test Cases

### 4.1 Authentication & Security (TC-AUTH)
- **TC-AUTH-01 (Passcode Creation)**: On fresh install, verify user must enter and confirm a 4-digit PIN before accessing dashboard.
- **TC-AUTH-02 (Biometric Gate)**: Enable biometrics in settings; lock app; resume app; verify fingerprint prompt appears immediately.
- **TC-AUTH-03 (Auth Gateway on Arm)**: Toggle Arm switch; verify Auth Gateway appears; cancel dialog; verify NO SMS was dispatched.
- **TC-AUTH-04 (Brute Force Lockout)**: Enter wrong PIN 5 times consecutively; verify keypad locks with 30-second countdown.

### 4.2 Multi-Site Management (TC-SITE)
- **TC-SITE-01 (Add Site)**: Add new site with valid SIM number; verify site appears in Devices list with default Disarmed status.
- **TC-SITE-02 (Duplicate SIM Check)**: Attempt to add another site with the same phone number; verify error banner is displayed.
- **TC-SITE-03 (Cascade Delete)**: Delete site after biometric confirmation; verify site is removed from `site_master` and all associated zones in `zone_master` are purged.

### 4.3 Control Operations & Emergency Actions (TC-CTRL)
- **TC-CTRL-01 (Arm Flow)**: Toggle Arm switch -> Pass biometric check -> Verify SMS sent -> Verify pending loader displays for up to 90s -> Receive SMS -> Verify state turns green Armed.
- **TC-CTRL-02 (Disarm Flow)**: Toggle Disarm switch -> Verify SMS sent -> Receive confirmation -> Verify state turns amber Disarmed.
- **TC-CTRL-03 (Hold-to-Activate Panic)**: Press and hold Panic button for 2.5s and release -> Verify controller resets and NO SMS is sent. Press and hold for full 3.0s -> Verify heavy vibration and `PANIC` SMS dispatched.
- **TC-CTRL-04 (Hold-to-Activate Reset)**: Trigger an active siren; press and hold Reset for 3.0s -> Verify phone siren halts immediately and `RESET` SMS dispatched.

### 4.4 Real-Time Alarm & Background Alerts (TC-ALRM)
- **TC-ALRM-01 (Foreground Alert)**: Send simulated `DIGITALS ALERT:` SMS while app is open; verify emergency modal appears and siren audio loops.
- **TC-ALRM-02 (Locked Screen Alert)**: Lock device display; send alarm SMS; verify screen turns ON, `LockScreenAlertActivity` displays over lock screen, and phone vibrates continuously.
- **TC-ALRM-03 (Acknowledge Action)**: Tap "Acknowledge" on alert dialog; verify siren sound stops immediately and record in `alarm_trigger` sets `is_acknowledged = 1`.

### 4.5 Dual-SIM & Hardware Compatibility (TC-DUALSIM)
- **TC-DUALSIM-01 (SIM Detection)**: Install two active SIMs; verify Settings displays both carriers (e.g. SIM 1 Airtel, SIM 2 Jio).
- **TC-DUALSIM-02 (Subscription Routing)**: Select SIM 2 as default; send an Arm command; verify Android OS transmits the SMS via SIM 2 slot.

---

## 5. Edge Cases & Resilience Testing

1. **Airplane Mode / No Carrier Service**:
   - Send command while in Airplane mode.
   - Verify app does not crash, logs `SKIPPED: no permission` or failure, and notifies user.
2. **Carrier Delay / Out-of-Order SMS Delivery**:
   - Simulate panel sending an old status SMS after a new alarm SMS.
   - Verify timestamp comparison prevents outdated status from overriding active breach state.
3. **App Killed by OS During Arm Pending**:
   - Trigger Arm command (enters 90s pending).
   - Kill app process via Android task manager.
   - Reopen app -> Verify `_refreshAllData()` checks stored pending timestamps and accurately resumes or expires pending state.
4. **SIM Running Out of SMS Balance**:
   - Test behavior when cellular carrier rejects SMS due to insufficient prepaid balance.
   - Verify `onSmsStatus` receives error and displays warning.

---

## 6. QA Execution Commands

```bash
# 1. Run Flutter static analysis & linter
flutter analyze

# 2. Run all unit and widget tests
flutter test

# 3. Run tests with code coverage
flutter test --coverage

# 4. Generate coverage HTML report (requires lcov)
genhtml coverage/lcov.info -o coverage/html
```
