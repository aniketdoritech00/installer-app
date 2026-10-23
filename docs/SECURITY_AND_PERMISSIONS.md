# DI-CQUR: Security & Permissions Specification

This document details the security model, permission state machine, and Android 13+ sideload protection mechanisms.

---

## 1. Security Model
- **Encrypted Credentials**: Master passcode and site panel PINs protected with secure storage (Android Keystore).
- **Sensitive Action Authorization**: Arm, Disarm, Silent Mode, Site Deletion, and Passcode modifications require biometric or Master Passcode re-verification.
- **SMS Sender Verification**: Native SmsReceiver validates sender against enabled sites in SQLite; spoofed or unknown numbers are dropped.

---

## 2. Android Permissions
- Runtime: SEND_SMS, RECEIVE_SMS, READ_SMS, READ_PHONE_STATE, READ_PHONE_NUMBERS, POST_NOTIFICATIONS.
- Special: USE_FULL_SCREEN_INTENT (Android 14+), WAKE_LOCK, DISABLE_KEYGUARD, RECEIVE_BOOT_COMPLETED.

---

## 3. Android 13/14 Sideload Restricted Settings
- Sideloaded APKs have SMS/Accessibility restricted by default.
- PermissionUtils.kt checks AppOpsManager noteOpNoThrow for android:access_restricted_settings.
- If restricted, presents educational screen guiding operator to App Settings -> 3 dots -> Allow restricted settings.
