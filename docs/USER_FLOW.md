# DI-CQUR: User Flow Specifications

This document outlines the user journeys, decision trees, and screen progressions in DI-CQUR.

---

## 1. Onboarding & App Launch Journey
1. Cold start launches SplashScreen with pulse logo.
2. Permission check:
   - If missing: routes to PermissionScreen (SMS, Phone, Notification, Sideload Restricted Settings).
   - If granted: proceeds to Auth check.
3. Auth check:
   - First-time: UserFormPage to set Name, Mobile, and 4-digit Master Passcode.
   - Returning: Biometric prompt (Fingerprint/Face) with fallback to 4-digit PIN.
4. Success routes to MainScreen (Devices Tab).

---

## 2. Alarm Panel Arming Journey
1. Operator toggles ARM switch on ControlScreen.
2. Auth modal prompts for Fingerprint or PIN.
3. On auth success, ControlCubit encodes command (e.g. "1234 ARM").
4. Outgoing SMS dispatched via selected SIM card slot.
5. Optimistic loading state active with 90-second confirmation timer.
6. When "DIGITALS ALERT: SYSTEM ARMED" arrives, switch solidifies green; on timeout, reverts with warning.

---

## 3. Emergency Breach & Siren Wakeup Journey
1. Inbound SMS arrives: "DIGITALS ALERT: Zone 1 Perimeter -> Alarm".
2. Native SmsReceiver (Priority 999) verifies sender SIM against enabled sites in SQLite.
3. Launches LockScreenAlertActivity over keyguard, turns screen on, loops siren audio.
4. Operator taps "Dismiss" (stops siren, stays on lockscreen) or "View In App" (stops siren, unlocks to Alarms tab).

---

## 4. 50-User Panel Synchronization Journey
1. Operator taps "Fetch All Users".
2. App sends "TEST USP 00" ... "TEST USP 45" with 200ms intervals.
3. Inbound responses parsed by parseUSPData and saved to panel_users table.
4. UI displays full list with role badges (Admin, Only Arm, Only Disarm, Arm/Disarm, Disabled).
