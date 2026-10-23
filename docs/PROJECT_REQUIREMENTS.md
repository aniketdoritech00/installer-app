# DI-CQUR: Project Requirements Document

## 1. Executive Summary & Vision
**DI-CQUR** is an offline, mission-critical security management terminal for physical alarm panels. The application functions entirely through **cellular SMS text messaging**, eliminating any dependency on cloud infrastructure, external servers, or active internet connectivity. 

The system bridges an Android mobile device with commercial and industrial security panels equipped with GSM dialers, wired sensor loops, wireless (RF) zones, sirens (hooters), and battery backup systems.

---

## 2. Target Environment & Stakeholders
- **Site Operator / Security Guard**: Daily operation: Arming, disarming, checking real-time battery and power telemetry, acknowledging alarms.
- **System Administrator / Installer**: System provisioning: Registering sites, setting sensor zone configurations, assigning panel user telephone slots, configuring entry/exit delays.
- **Physical Hardware Target**: Microcontroller-based security alarm panels (e.g., Digitals / Doritech hardware) equipped with a 2G/4G GSM modem and SIM card.
- **Operating System**: **Android 8.0 (API 26) to Android 15 (API 35)**. Primary native telephony, background broadcast reception, and lockscreen takeover depend on Android OS capabilities. *(iOS is not supported for background/offline SMS operation)*.

---

## 3. Functional Requirements
### 3.1 Device & Site Management
- **FR-01 (Site Registration)**: Register alarm sites (Name, Address, SIM, Protocol, PIN, Zones).
- **FR-02 (Site Modification & Deletion)**: Update site parameters or delete with auth guard.
- **FR-03 (Device Enable/Disable Toggle)**: Toggle active status of sites.

### 3.2 Real-Time Panel Control
- **FR-04 (Arming & Disarming)**: Operator toggles Armed/Disarmed with biometric/PIN authorization. 90-second confirmation window.
- **FR-05 (Manual Panic Activation)**: 3.0-second continuous hold action triggers Panic command.
- **FR-06 (System Reset)**: 3.0-second continuous hold action sends RESET command.
- **FR-07 (Silent Mode / Hooter Control)**: Toggle audible vs silent mode (SILENT 0 / SILENT 1).

### 3.3 Emergency Breach & Lockscreen Alerting
- **FR-08 (Background SMS Interception)**: Priority 999 BroadcastReceiver intercepts SMS when phone is locked.
- **FR-09 (Site Verification)**: Receiver verifies sender against local SQLite database.
- **FR-10 (Lockscreen Wakeup & Siren Sounding)**: Wakes device, bypasses keyguard, plays high-priority USAGE_ALARM siren.
- **FR-11 (Alert Actions)**: Operator choices: Dismiss (stops siren) or View In App (opens Alarms screen).

### 3.4 Hardware Telemetry & Health Monitoring
- **FR-12 (Health Packet Parsing)**: Parses AC Mains, Solar volt, Battery status (NORMAL/LOW), GSM Signal RSSI, and Loop states.
- **FR-13 (Priority Sorting)**: Categorizes devices into Critical (Low Battery), Moderate (AC Down), Normal.
- **FR-14 (Manual Diagnostics)**: On-demand STATUS command polling.

### 3.5 Zone Configuration & Management
- **FR-15 (Zone Properties)**: Configure Instant, Delayed, 24h Fire, Tilt, Vibration, Switch modes.
- **FR-16 (Dual-Mode Labeling)**: Custom human-readable labels for Wired and Wireless RF sensors.

### 3.6 Panel User Access Control (50 Slots)
- **FR-17 (Sliding Window User Sync)**: Syncs 50 user dialer slots in 5-slot blocks.
- **FR-18 (Role Assignment)**: Configure DISABLE, ADMIN, ONLY_ARM, ONLY_DISARM, ARM_DISARM roles.

### 3.7 Dual-SIM Telephony Routing
- **FR-19 (SIM Selection)**: Designate physical SIM slot for outgoing SMS via SubscriptionManager.

### 3.8 Logging & Audit Trails
- **FR-20 (Action & Command Logging)**: Outgoing and incoming SMS logged to SQLite.
- **FR-21 (Excel Export)**: Date-filtered command logs exportable to .xlsx.
- **FR-22 (Database Backup)**: All tables exportable to CSV in background isolate.

---

## 4. Non-Functional Requirements (NFRs)
- **NFR-01 (Offline Capability)**: 100% functionality without internet.
- **NFR-02 (Emergency Alert Latency)**: Lockscreen siren triggers in < 500ms.
- **NFR-03 (Zero Main-Thread ANR)**: SQLite queries run on Dispatchers.IO via goAsync().
- **NFR-04 (UI Frame Performance)**: 60 FPS scrolling and transitions.
- **NFR-05 (UI Design Fidelity)**: 100% visual parity with original design.
- **NFR-06 (Memory Safety)**: Proper disposal of cursors, audio players, and streams.
