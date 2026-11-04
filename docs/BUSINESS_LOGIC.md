# DI-CQUR: Business Logic & Protocol Specification

This document details the exact business rules, protocol encodings, validation heuristics, and
algorithmic logic implemented in DI-CQUR.

---

## 1. Cellular SMS Protocol Engine

All valid incoming messages must start with "DIGITALS ALERT:".
Categories:

1. **healthStatus**: contains MAINS, BATTERY, SIGNAL, VOLT, or HEALTH.
2. **panelUserData**: contains USP or % separated records with phone numbers.
3. **systemStatus**: contains ARMED or DISARMED without ALARM/RESET.
4. **configurationChange**: contains PASSCODE CHANGED, LABEL:, DELAY TIME CHANGED, etc.
5. **alarmEvent**: contains ALARM or RESET.

On Android, the native SMS receiver persists panel replies even when the Flutter process is not
running. Status fields are merged into the latest status row for the normalized sender number, and
the raw reply is recorded in `command_logs`. Native receive timestamps use ISO-8601 ordering so
the Flutter app displays the most recently received values after it resumes.

---

## 2. Outgoing Command Builder

Formulas based on site.smsProtocolType:

- **None**: `<Command>` (e.g. `ARM`)
- **ID-Passcode**: `<PanelPin> <Command>` (e.g. `1234 ARM`)
- **Passcode**: `<UserId><PanelPin> <Command>` (e.g. `011234 ARM`)

---

## 3. Phone Number Normalization

All incoming headers and stored numbers are stripped of non-numeric characters and normalized to the
**last 10 digits** to guarantee 100% match accuracy.

---

## 4. Pre-Panic State Caching

- When an alarm breach occurs while Armed, system records prePanicArmState = true and enters PANIC
  mode.
- When Reset is confirmed, if prePanicArmState was true, system automatically restores to Armed;
  otherwise Disarmed.
- Reset also restores all zone loops in zone_master to active = 1.

---

## 5. Sliding Window User Algorithm

- Query: `TEST USP <windowStart>` (e.g. 00, 05, 10).
- Response: `<windowStart>,<Name>,<Mobile>,<Role>,<Group>%...`
- Slot Index: `AbsoluteSlot = windowStart + recordPosition` (0 to 49).