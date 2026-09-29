# PROJECT REQUIREMENTS DOCUMENT (PRD)
## Project Name: DI-CQUR (Offline Alarm Panel Control via SMS)
**Document Version:** 1.0.0  
**Date:** September 2026  
**Status:** Approved Architecture Draft  

---

## 1. Executive Summary & Problem Statement

### 1.1 Overview
**DI-CQUR** is an offline-first mobile security management application engineered to remotely monitor, configure, arm/disarm, and control physical GSM/IoT security alarm panels manufactured by Doritech. 

Unlike standard IoT applications that rely on cloud servers, MQTT brokers, or constant internet connectivity, DI-CQUR operates in mission-critical environments where:
- Internet connectivity is unavailable, unreliable, or intentionally air-gapped for security.
- Alarm control panels communicate exclusively through 2G/4G GSM cellular networks via Short Message Service (SMS) text commands and telemetry alerts.
- Data privacy, local storage, and instantaneous local alarm alerting (siren/vibration) take absolute precedence.

### 1.2 Core Business Value
- **Zero Cloud Infrastructure Cost**: Eliminates server hosting, cloud database, and API gateway recurring costs.
- **Air-Gapped Operational Security**: Panel control and state history are kept entirely on the local device, removing attack vectors associated with cloud breaches.
- **Immediate Emergency Response**: In the event of an intrusion, fire, or tamper alert, the panel issues a direct SMS broadcast that triggers high-priority local audio alarms and full-screen emergency notifications on the operator's smartphone.

---

## 2. Target Audience & Stakeholders

| Stakeholder Role | Primary Responsibilities & Needs | Key User Tasks |
| :--- | :--- | :--- |
| **System Administrator** | Full system setup, site onboarding, user credential configuration. | Register sites, assign panel user slots (USP), set dial retry counts, configure protection modes. |
| **Security Installer / Technician** | Field deployment, zone testing, sensor calibration. | Configure zone labels, set zone properties (Instant, Delay, Fire, Vibration, Tilt), test loop responses. |
| **Site Owner / Supervisor** | Daily security posture management, incident review. | Arm/Disarm sites, monitor power/battery health, inspect command audit trails, export logs. |
| **Guard / Operator** | Emergency response, alert acknowledgment. | Receive real-time alarm alerts, silence sirens, trigger hold-to-activate Panic/Reset commands. |

---

## 3. Scope of the System

### 3.1 In-Scope Capabilities
1. **Multi-Site Panel Management**:
   - Register, update, toggle active status, and delete multiple alarm panel sites.
   - Store site metadata (Site Name, SIM phone number, SMS Protocol Type, Panel PIN, Panel User ID, Time Zone, Business Hours, Contact Details, Zone Count, GPS Coordinates).
2. **System Control & Automation**:
   - Total System Arm / Disarm, independent Wired Arm/Disarm, and independent RF Arm/Disarm.
   - Hold-to-activate (3-second duration) Emergency Panic and System Reset.
   - Toggle panel Silent Mode / Hooter status.
   - Synchronize panel RTC clock with mobile device clock.
3. **Hardware Health Monitoring**:
   - Query and parse panel telemetry: AC Mains power status, Solar power status, Backup battery voltage & status, GSM signal strength (CSQ/dBm), and zone integrity.
4. **Alarm & Alert Management**:
   - Intercept, decrypt/parse incoming `DIGITALS ALERT:` messages in foreground and background.
   - Differentiate alert categories (Zone Burglary, Fire, Tamper, Panic, Medical, Power Failure).
   - Trigger native audio siren and vibration alerts.
   - Persistent alert record tracking and status acknowledgment.
5. **Zone Master & Zone Property Configuration**:
   - Manage up to 16+ Wired zones and RF wireless zones per panel.
   - Configure Zone Names, Labels, RF Labels, and Alert Messages.
   - Configure Zone Modes (Instant, Delayed, Fire, Auto, Tilt, Vibration, Switch, Hooter) and Response Times.
6. **Panel User Directory (USP)**:
   - Configure and sync up to 50 panel user phone slots (00 to 49) partitioned into 5-user windows.
   - Assign user types (Admin, User, Technician) and receiver groups.
7. **Offline Database & Audit Trail**:
   - Comprehensive SQLite database storing all sites, users, device statuses, alerts, zone masters, and raw SMS command logs.
   - Audit logging tracking who sent which command, at what time, with delivery status.
8. **App Security & Local Access Control**:
   - Biometric fingerprint/face unlock and 4-digit PIN authentication gateway prior to critical operations.

### 3.2 Out-of-Scope Capabilities
- Direct cloud synchronization or multi-device real-time sync (unless manual database export/import is utilized).
- Video surveillance / CCTV camera streaming.
- Native iOS background SMS interception (iOS sandbox strictly prohibits programmatic reading of incoming SMS; the app is Android-first for full SMS automation).

---

## 4. Functional Requirements

### 4.1 Site Management Module (REQ-SITE)
- **REQ-SITE-001**: The system must allow users to register an alarm panel site with a unique SIM phone number.
- **REQ-SITE-002**: The system must enforce validation on phone numbers (must normalize whitespace, dashes, and international prefixes).
- **REQ-SITE-003**: The system must support three SMS Protocol Protection Modes:
  1. `None`: Raw commands sent without credentials.
  2. `Passcode`: Commands prepended with 4-digit Panel PIN.
  3. `ID-Passcode`: Commands prepended with Panel User ID + 4-digit PIN.
- **REQ-SITE-004**: The system must allow enabling or disabling a site. Inactive sites must suppress all incoming alerts and block outgoing commands.
- **REQ-SITE-005**: Site deletion must require explicit user confirmation and biometric/passcode authorization. Deletion must cascade to delete associated device status, zone records, and panel users.

### 4.2 Control Operations Module (REQ-CTRL)
- **REQ-CTRL-001**: The system must provide a primary Arm/Disarm toggle with real-time feedback.
- **REQ-CTRL-002**: Triggering Arm or Disarm must require Biometric / PIN authorization via the Auth Gateway.
- **REQ-CTRL-003**: Upon sending an Arm/Disarm SMS, the system must set an optimistic pending loader and initiate a 90-second timeout timer.
- **REQ-CTRL-004**: If the panel responds within 90 seconds, the state must update to Armed or Disarmed, clearing pending status. If 90 seconds elapse without response, the system must transition to a Failed/Retry state.
- **REQ-CTRL-005**: The Panic button must require continuous press-and-hold for exactly 3 seconds with visual progress indicator before dispatching `PANIC` SMS.
- **REQ-CTRL-006**: The Reset button must require continuous press-and-hold for exactly 3 seconds, silencing local phone sirens and dispatching `RESET` SMS.
- **REQ-CTRL-007**: The system must allow toggling panel Silent Mode (`SILENT 1` / `SILENT 0`) with authentication and 90-second timeout tracking.

### 4.3 Telemetry & Health Monitoring Module (REQ-HLTH)
- **REQ-HLTH-001**: The system must allow sending a `STATUS` query to retrieve comprehensive hardware telemetry.
- **REQ-HLTH-002**: The system must parse multi-line health SMS responses and extract:
  - `Mains Power` (OK / FAIL / NOT AVAILABLE)
  - `Solar Power` (Present / Absent)
  - `Battery` (NORMAL / LOW / Critical Voltage)
  - `Signal` (GSM signal bar rating or CSQ value)
  - `System Status` (ARMED / DISARMED)
  - `Wired Status` / `RF Status` (Normalized zone open/close status)
  - `Wired Alarm` / `RF Alarm` / `Ext Alarm` (Active trigger strings)
- **REQ-HLTH-003**: The device health screen must prioritize devices into Critical (Battery low), Moderate (Mains fail), and Normal categories.

### 4.4 Alarm Interception & Notification Module (REQ-ALRM)
- **REQ-ALRM-001**: The system must run a background SMS broadcast receiver capable of intercepting incoming messages starting with `DIGITALS ALERT:`.
- **REQ-ALRM-002**: If the app is in foreground, a high-priority alert dialog and audio tone must be triggered immediately.
- **REQ-ALRM-003**: If the app is in background or phone is locked, the system must invoke a native Android Full-Screen Intent notification (`LockScreenAlertActivity`) with recurring siren audio and vibration until acknowledged.
- **REQ-ALRM-004**: Parsed alerts must be stored in the `alarm_trigger` database table, extracting Timestamp, Operator/Zone, Event Type, and Message payload.
- **REQ-ALRM-005**: Active alarms must match the triggering zone against the `zone_master` database table by index or label and highlight the breached zone in red.

### 4.5 Zone Configuration Module (REQ-ZONE)
- **REQ-ZONE-001**: The system must maintain a master zone record for each site with zone index (1 to N), Wired Label, RF Label, and Enable/Disable status.
- **REQ-ZONE-002**: Users must be able to update zone text labels (`LABEL <zoneIndex>,<label>`).
- **REQ-ZONE-003**: Users must be able to configure zone modes (`ZONE <configCode>`) for:
  - Instant Zone (Mode 1)
  - Delayed Zone (Mode 2)
  - 24-Hour Fire Zone (Mode 3)
  - Auto-Config Zone (Mode 4)
  - Tilt Sensor Zone (Mode 5)
  - Vibration Sensor Zone (Mode 6)
  - Combined Tilt + Vibration Zone (Mode 7)
  - Switch Mode Zone (Mode 8)
  - Hooter Output (Mode 9)
  - Disable Zone (Mode 0)
- **REQ-ZONE-004**: Changes made in the UI must generate corresponding SMS commands and update local SQLite state upon panel confirmation.

### 4.6 Panel Users Management Module (REQ-PUSR)
- **REQ-PUSR-001**: The system must manage 50 user phone slots (00 to 49) per panel.
- **REQ-PUSR-002**: Panel users must be programmed via paginated USP SMS packets containing up to 5 user records per message:
  `USP <windowCode>,<name>,<phone>,<typeIndex>,<group>%...`
- **REQ-PUSR-003**: The system must track window mappings in `panel_user_code_window_map` to associate received window responses back to specific slot ranges (0-4, 5-9, etc.).

### 4.7 Audit Trail & System Logging Module (REQ-LOG)
- **REQ-LOG-001**: Every outgoing SMS must be logged in `command_log` with Status = `SEND` and exact timestamp.
- **REQ-LOG-002**: Every received response SMS must be logged in `command_log` (or `action_log`) with Status = `Received`.
- **REQ-LOG-003**: High-level business actions must be recorded in `audit_logs` capturing User Name, Site Name, Action Type, SMS Command, Response, and Status.
- **REQ-LOG-004**: The system must support searching, filtering (by Date, Status, Action), and generating PDF reports of audit logs.

---

## 5. Non-Functional Requirements

### 5.1 Performance & Latency
- **NFR-PERF-001**: Local SQLite queries must execute in under 50ms for lists up to 1,000 log records.
- **NFR-PERF-002**: Incoming SMS processing and parsing must complete within 200ms of Android broadcast receipt.
- **NFR-PERF-003**: UI state transitions (e.g. initiating 3s panic animation, opening bottom sheets) must maintain 60 FPS without frame drops.

### 5.2 Reliability & Fault Tolerance
- **NFR-REL-001**: The app must never enter an inconsistent state if an SMS is dropped by the cellular carrier; optimistic states must gracefully expire after 90 seconds.
- **NFR-REL-002**: Duplicate incoming SMS messages (frequently caused by cellular network retries) must be deduplicated by timestamp and content hash.
- **NFR-REL-003**: Database writes must use SQLite transactions to prevent partial writes during unexpected app termination.

### 5.3 Security & Access Control
- **NFR-SEC-001**: Passcodes must never be stored in plaintext. They must be securely stored using OS Keystore / encrypted preferences.
- **NFR-SEC-002**: The app must provide an auto-lock mechanism requiring passcode/biometric re-authentication after being placed in background for more than 5 minutes.
- **NFR-SEC-003**: Incoming SMS messages from numbers not matching an active site in `site_master` must be rejected or tagged as unknown to prevent spoofing.

### 5.4 Usability & Accessibility
- **NFR-USE-001**: Emergency Panic and Reset controls must feature distinct colors (Red for Panic, Purple/Orange for Reset), large touch targets (minimum 64x64 dp), and haptic feedback.
- **NFR-USE-002**: Dark theme must be fully supported with high-contrast status colors compliant with WCAG AA standards.

---

## 6. Assumptions, Dependencies & Constraints

### 6.1 Assumptions
1. The host smartphone contains an active, funded SIM card capable of sending standard SMS text messages.
2. The user has granted Android runtime permissions: `SEND_SMS`, `RECEIVE_SMS`, `READ_PHONE_STATE`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, and `USE_BIOMETRIC`.
3. The Doritech alarm panel maintains an active GSM cellular connection with adequate signal strength.

### 6.2 Constraints
1. **SMS Length Limitation**: Single SMS payloads must ideally fit within standard 160 GSM 7-bit characters (or handle multi-part PDU concatenation reliably).
2. **Platform Dependency**: Primary features (direct silent SMS dispatch, telephony subscription ID selection, background SMS interception) are restricted to Android OS.
3. **No Direct ACK Protocol**: SMS delivery receipts only confirm delivery to the carrier network, not panel processing; application-level ACK is achieved solely by parsing response SMS.

---

## 7. Identified Ambiguities & Open Questions

> [!IMPORTANT]
> **Open Technical Clarifications Required Before Full Implementation**:
> 1. **Multi-SIM Auto-Routing**: When a dual-SIM smartphone is used, should the app enforce a globally configured default SIM slot, or prompt the user if the default SIM has no network coverage?
> 2. **Panel Protocol Variations**: Are there different panel hardware revisions (e.g. 8-zone vs 16-zone vs 32-zone) that require dynamic command syntax or response parsing?
> 3. **Log Retention & Purge Policy**: With heavy SMS traffic, SQLite logs could grow indefinitely. Should an automated purge policy (e.g. retain last 90 days or max 5,000 entries) be implemented?
> 4. **SMS Cost Warnings**: Should the app include an option to alert users when a bulk operation (like syncing 50 panel users via 10 USP messages) will dispatch multiple SMS messages?
