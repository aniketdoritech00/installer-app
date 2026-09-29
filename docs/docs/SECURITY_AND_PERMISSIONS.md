# SECURITY & PERMISSIONS SPECIFICATION
## Project Name: DI-CQUR (Offline Alarm Panel Control via SMS)
**Document Version:** 1.0.0  
**Date:** September 2026  
**Status:** Security Architecture & Permissions Guide  

---

## 1. Threat Model & Security Architecture

DI-CQUR operates in high-risk physical security environments where mobile software controls real-world intrusion alarms, fire sensors, sirens, and building perimeters.

### 1.1 Threat Matrix & Mitigations

| Threat Vector | Potential Impact | DI-CQUR Security Mitigation |
| :--- | :--- | :--- |
| **SMS Spoofing** | Attacker transmits fake SMS pretending to be an alarm panel, claiming the system is Disarmed or in Alarm. | **Sender Verification & Whitelisting**: Incoming SMS must match the exact normalized phone number of an active site in `site_master`. Unknown numbers are discarded. Panel protocol modes also support response verification. |
| **Unauthorized Device Access** | An unauthorized individual gains access to the unlocked phone and disarms premises. | **Auth Gateway**: High-risk actions (Arm, Disarm, Silent mode, Site deletion, Passcode change) require immediate Biometric or 4-digit PIN re-authentication. |
| **Accidental Panic / Reset** | Accidental pocket-touch or child interaction triggers emergency services or mutes sirens. | **3-Second Hold Gesture**: Panic and Reset buttons cannot be triggered by a single tap; they require a continuous, uninterrupted 3.0-second press with continuous visual/haptic progress. |
| **Tampering with Hardware PIN** | Attacker attempts to change panel master PIN. | **Tiered Access**: Only users with Admin authority can view or modify panel PIN settings; all changes require local passcode re-verification. |
| **Data Leakage via Cloud** | Corporate security configuration leaked via cloud servers. | **Air-Gapped Local Architecture**: 100% offline local SQLite storage. No third-party network SDKs, cloud databases, or remote telemetry trackers exist in the application. |

---

## 2. Android Runtime Permissions Matrix

To provide autonomous background monitoring and silent SMS dispatch, DI-CQUR requires specific Android OS permissions declared in `AndroidManifest.xml`:

| Android Permission | Protection Level | Purpose & Technical Justification | Impact if Denied |
| :--- | :---: | :--- | :--- |
| `android.permission.SEND_SMS` | Dangerous | Required to silently dispatch control commands (`ARM`, `DISARM`, `PANIC`, `STATUS`) to the panel. | **Critical Failure**: System cannot transmit any control commands. App falls back to launching external SMS composer. |
| `android.permission.RECEIVE_SMS` | Dangerous | Required by `another_telephony` and native broadcast receivers to intercept panel responses in background. | **Critical Failure**: App cannot detect incoming alarm alerts or status responses automatically. |
| `android.permission.READ_SMS` | Dangerous | Allows reading incoming message history to verify message delivery state. | Low impact; background receiver handles active alerts directly. |
| `android.permission.READ_PHONE_STATE` | Dangerous | Required by Android `SubscriptionManager` to detect multi-SIM cards and read SIM subscription IDs. | **High Impact**: Dual-SIM carrier selection fails; app can only use default OS SIM. |
| `android.permission.READ_PHONE_NUMBERS` | Dangerous | Reads mobile numbers assigned to installed SIMs for display in SIM selection settings. | Low impact; SIMs displayed by slot index and carrier name instead of number. |
| `android.permission.USE_BIOMETRIC` | Normal | Interfaces with Android BiometricPrompt for fingerprint and face unlock. | Medium impact; app falls back to 4-digit PIN authentication. |
| `android.permission.POST_NOTIFICATIONS` | Dangerous (Android 13+) | Required to display background emergency alarm notifications and persistent foreground alerts. | **High Impact**: User will not receive visual alerts when phone is locked or app is in background. |
| `android.permission.USE_FULL_SCREEN_INTENT` | Normal / Special | Allows `LockScreenAlertActivity` to turn on the screen and display emergency intrusion modals over lockscreen. | **High Impact**: Phone will not wake up or show full-screen emergency UI when an alarm occurs. |
| `android.permission.WAKE_LOCK` | Normal | Keeps CPU awake for 15 seconds after receiving an alarm SMS to ensure siren audio starts playing. | Audio siren may be throttled or delayed by OS battery optimization. |
| `android.permission.VIBRATE` | Normal | Drives high-intensity SOS vibration patterns during incoming alarms. | Vibration suppressed; audio siren still plays. |
| `android.permission.RECEIVE_BOOT_COMPLETED` | Normal | Re-registers background SMS listener service when the Android device restarts. | App must be manually opened once after reboot to resume background monitoring. |
| `android.permission.SYSTEM_ALERT_WINDOW` | Special | Allows overlaying alert banners on top of other running apps during critical intrusions. | Urgent banners restricted to notification shade. |

---

## 3. Permission Request & Degradation Workflow

```mermaid
flowchart TD
    AppLaunch([App Launch]) --> CheckPerms{Are SMS & Phone Permissions Granted?}
    CheckPerms -- Yes --> RunApp[Proceed to Dashboard]
    CheckPerms -- No --> ShowRationale[Display Educational Permission Sheet]
    ShowRationale --> UserClicksGrant[User Taps 'Grant Permissions']
    UserClicksGrant --> RequestAndroid[Invoke Android OS Permission Dialogs]
    RequestAndroid --> Result{OS Result}
    Result -- All Granted --> RunApp
    Result -- Denied Once --> ShowRetryPrompt[Display Warning: 'Limited Functionality']
    ShowRetryPrompt --> AllowRetry[Allow User to Re-request]
    Result -- Permanently Denied --> ShowSettingsLink[Display 'Open App Settings' Modal]
    ShowSettingsLink --> OpenSettings[Launch Android App Details Settings]
```

---

## 4. Session Management & Access Control

### 4.1 Auto-Lock Inactivity Timer
- When the user places the app in background or locks the phone, a timestamp is recorded.
- If the elapsed time in background exceeds **5 minutes (300 seconds)**, the app session locks automatically.
- Upon resumption, the app transitions to `AuthGatewayScreen`, requiring Biometric or PIN verification before displaying any site data.

### 4.2 Failed Passcode Lockout Policy
To prevent brute-force attacks against the 4-digit PIN:
- **Attempts 1 to 4**: Invalid PIN causes shake animation and haptic error feedback.
- **Attempt 5**: Keypad is disabled for **30 seconds**. A countdown timer is displayed ("Too many failed attempts. Try again in 30s").
- **Subsequent 3 Failures**: Keypad is disabled for **5 minutes**.

---

## 5. Data Privacy & Local Retention

1. **Zero External Network Calls**: The app does not include internet network permissions (`android.permission.INTERNET` is omitted or strictly restricted), providing absolute mathematical guarantee that no credentials, phone numbers, or alarm logs leave the device over the web.
2. **Encrypted Storage**: Sensitive credentials (panel PIN, master passcode) are stored using platform-secure storage (`flutter_secure_storage` / Android KeyStore EncryptedSharedPreferences).
3. **Audit Immutability & Purge Controls**:
   - Audit logs are append-only.
   - The administrator can trigger an explicit "Clear All Logs" action from Settings, which requires master PIN verification and records an audit log entry of the purge event.
