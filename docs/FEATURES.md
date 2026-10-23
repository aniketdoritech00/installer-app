# DI-CQUR: Feature Specification Document

This document defines all features implemented in the DI-CQUR offline alarm panel terminal.

---

## 1. Feature Catalog Overview
- **Module 1: Authentication & App Protection**: Master Setup, Biometric Unlock, 4-Digit Passcode Gate.
- **Module 2: Device & Site Management**: Add Site, Edit Site, Delete Site (Cascade + Auth), Enable/Disable Toggle.
- **Module 3: Panel Control Operations**: Arm, Disarm, 3-Second Hold Panic, 3-Second Hold Reset, Silent Mode/Hooter.
- **Module 4: Real-Time Breach Alerting**: Native Lockscreen Siren (USAGE_ALARM), Active Alarms List, Remote Alarm Clear.
- **Module 5: Hardware Health & Telemetry**: Automated Telemetry Ingestion, Priority Ranking, On-Demand STATUS Poll.
- **Module 6: Sensor Zone Configuration**: Zone Properties (Instant, Fire, Tilt), Dual-Mode Labeling (Wired vs RF), Loop Toggles.
- **Module 7: Panel User Management (50 Slots)**: Fetch 50 Users (TEST USP Sliding Window), Save User Role, Delete User.
- **Module 8: System Parameters & Time Sync**: RTC Clock Sync, Update PIN (PASS), Set Delays (DELAY), Set Siren Time (ALARM), Set Retries (RETRY), Change Mode.
- **Module 9: Telephony & Local Auditing**: Dual-SIM Selector (SubscriptionManager), Command Logs with Date Filters, Excel Export, CSV Backup.

---

## 2. Key Feature Mechanics
- **3-Second Hold Action**: Radial animation for 3000ms. Premature release cancels; full hold triggers haptic and command.
- **Lockscreen Siren Wakeup**: Native BroadcastReceiver (Priority 999) wakes phone and plays looping siren bypassing DND.
- **50-User Sliding Window**: Loops 00, 05, 10 ... 45 with 200ms spacing. Parses % delimited records into absolute indices 0..49.
