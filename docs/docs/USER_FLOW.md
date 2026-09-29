# USER FLOWS & INTERACTION JOURNEYS
## Project Name: DI-CQUR (Offline Alarm Panel Control via SMS)
**Document Version:** 1.0.0  
**Date:** September 2026  
**Status:** User Experience Specification  

---

## 1. Flow 1: Initial App Launch & First-Time Onboarding

```mermaid
flowchart TD
    Start([Launch DI-CQUR App]) --> CheckFirstLaunch{Is First Launch?}
    CheckFirstLaunch -- Yes --> Splash[Splash Screen Display]
    Splash --> RequestPerms[Request Core Permissions: SMS, Phone, Notifications]
    RequestPerms --> PermGranted{Permissions Granted?}
    PermGranted -- No --> ShowPermsNotice[Show Permission Rationale Dialog] --> RequestPerms
    PermGranted -- Yes --> CreatePasscode[Create Master 4-Digit Passcode]
    CreatePasscode --> ConfirmPasscode[Confirm 4-Digit Passcode]
    ConfirmPasscode --> CheckBiometrics{Device Has Biometrics?}
    CheckBiometrics -- Yes --> PromptBiometric[Prompt to Enable Fingerprint / Face Unlock]
    CheckBiometrics -- No --> DetectSIMs[Detect Installed SIM Cards]
    PromptBiometric --> DetectSIMs
    DetectSIMs --> MultiSIMCheck{Multiple SIMs Detected?}
    MultiSIMCheck -- Yes --> SelectDefaultSIM[Prompt User to Select Default Alarm SIM]
    MultiSIMCheck -- No --> SaveDefaultSIM[Auto-select Single SIM]
    SelectDefaultSIM --> InitDB[(Initialize SQLite Database v16)]
    SaveDefaultSIM --> InitDB
    InitDB --> MainDashboard([Navigate to Main Dashboard])
    CheckFirstLaunch -- No --> AuthGateway([Go to Flow 2: Daily Authentication])
```

---

## 2. Flow 2: Daily Authentication & App Unlock

```mermaid
flowchart TD
    ColdStart([Open App / Resume from Background > 5 mins]) --> CheckBioPref{Is Biometric Enabled?}
    CheckBioPref -- Yes --> TriggerBiometric[Prompt Hardware Biometric Sheet]
    TriggerBiometric --> BioSuccess{Biometric Match?}
    BioSuccess -- Yes --> AccessGranted([Unlock to Main Dashboard])
    BioSuccess -- No / Cancel --> ShowPINFallback[Show 4-Digit Passcode Screen]
    CheckBioPref -- No --> ShowPINFallback
    ShowPINFallback --> InputPIN[User Enters 4 Digits]
    InputPIN --> VerifyPIN{PIN Matches Keystore?}
    VerifyPIN -- Yes --> AccessGranted
    VerifyPIN -- No --> ShakeError[Haptic Error + Shake Animation + Clear PIN]
    ShakeError --> RetryLimit{Failed Attempts >= 5?}
    RetryLimit -- Yes --> LockoutTimer[Lockout Screen for 30 Seconds] --> ShowPINFallback
    RetryLimit -- No --> ShowPINFallback
```

---

## 3. Flow 3: Site Onboarding & Device Setup

```mermaid
flowchart TD
    Dashboard([Devices Screen]) --> ClickAdd[Click '+' Floating Action Button]
    ClickAdd --> OpenAddForm[Open AddDeviceForm]
    OpenAddForm --> InputDetails[Input Site Name, Phone Number, Panel Type, PIN, Zones]
    InputDetails --> SelectProtocol[Select SMS Protocol: None | Passcode | ID-Passcode]
    SelectProtocol --> ClickSave[Click 'Save Device']
    ClickSave --> ValidateForm{Form Valid?}
    ValidateForm -- No --> ShowFieldErrors[Highlight Incomplete/Invalid Fields]
    ValidateForm -- Yes --> CheckUniquePhone{Phone Number Unique in DB?}
    CheckUniquePhone -- No --> ShowDuplicateError[Show 'Site with this number already exists']
    CheckUniquePhone -- Yes --> InsertSite[(Insert into site_master)]
    InsertSite --> GenZoneRecords[(Generate Default zone_master records for N zones)]
    GenZoneRecords --> SendInitialStatus{Send Initial Status Query?}
    SendInitialStatus -- Yes --> DispatchStatusSMS[Send 'STATUS' SMS to Panel]
    SendInitialStatus -- No --> RefreshList[Refresh Devices Screen]
    DispatchStatusSMS --> RefreshList
    RefreshList --> EndAddSite([Site Active on Dashboard])
```

---

## 4. Flow 4: Control Operations: Arming & Disarming

```mermaid
flowchart TD
    ControlScreen([Control Screen Open]) --> UserAction{Toggle Arm/Disarm Switch}
    UserAction --> OpenAuthGateway[Open AuthGateway Interceptor]
    OpenAuthGateway --> VerifyAuth{Biometric or PIN Valid?}
    VerifyAuth -- No --> CancelAction[Action Cancelled - No SMS Sent]
    VerifyAuth -- Yes --> CloseGateway[Close Modal + Haptic Feedback]
    CloseGateway --> CheckSIMConfig{Selected SIM Ready?}
    CheckSIMConfig -- No --> PromptSIMSelection[Prompt User to Pick Active SIM]
    CheckSIMConfig -- Yes --> ConstructSMS[Construct SMS Command: 'ARM' or 'DISARM']
    ConstructSMS --> ApplyProtection[Prepend PIN or UserID+PIN per Protocol Mode]
    ApplyProtection --> DispatchSMS[Dispatch SMS via Native sim_sms_channel]
    DispatchSMS --> LogCommand[(Log Command in command_log with Status 'SEND')]
    DispatchSMS --> StartPendingState[UI State: isArmingDisarming = true]
    StartPendingState --> Start90sTimer[Start 90-Second Timeout Timer]
    Start90sTimer --> AwaitSMS{Incoming SMS Received?}
    
    AwaitSMS -- Yes (Response: 'ARMED' or 'DISARMED') --> MatchResponse{Does Response Match Target State?}
    MatchResponse -- Yes --> CancelTimer[Cancel 90s Timer]
    CancelTimer --> UpdatePrefs[(Save System State in AppPreferences)]
    UpdatePrefs --> SetSuccessState[UI State: isArmingDisarming = false, Status Updated]
    
    MatchResponse -- No (or 'RESET') --> CheckPendingState{Is Target State Still Pending?}
    CheckPendingState -- Yes --> IgnoreReset[Ignore Reset & Continue Loader] --> AwaitSMS
    
    AwaitSMS -- No (90s Timer Expires) --> TimeoutTriggered[Timeout Elapsed]
    TimeoutTriggered --> SetFailedState[UI State: armingDisarmingFailed = true]
    SetFailedState --> SaveRetryFlag[(Save armDisarmLastAttemptFailed = true)]
    SaveRetryFlag --> ShowRetryButton[Display Retry Action Button on Switch]
```

---

## 5. Flow 5: Emergency Panic (Hold 3s)

```mermaid
flowchart TD
    ControlScreen([Control Screen Open]) --> HoldPanic[User Press & Holds PANIC Button]
    HoldPanic --> StartTimer[Start 3-Second Animation Controller]
    StartTimer --> SweepAnimation[Render Circular Sweep Progress + Haptic Ticks]
    SweepAnimation --> UserReleasedEarly{Touch Released Before 3.0s?}
    UserReleasedEarly -- Yes --> ResetController[Reset Animation Controller to 0 - No Action]
    UserReleasedEarly -- No (3.0s Reached) --> HapticHeavy[Trigger Heavy Impact Haptic Feedback]
    HapticHeavy --> ConstructPanic[Construct 'PANIC' SMS Command]
    ConstructPanic --> SendSMS[Send SMS to Panel]
    SendSMS --> LogPanic[(Log in command_log & audit_logs)]
    SendSMS --> ShowSuccessToast[Show 'Emergency PANIC Signal Sent' Banner]
```

---

## 6. Flow 6: System Reset (Hold 3s)

```mermaid
flowchart TD
    ControlScreen([Control Screen Open]) --> HoldReset[User Press & Holds RESET Button]
    HoldReset --> StartTimer[Start 3-Second Animation Controller]
    StartTimer --> SweepAnimation[Render Circular Sweep Progress]
    SweepAnimation --> UserReleasedEarly{Touch Released Before 3.0s?}
    UserReleasedEarly -- Yes --> ResetController[Reset Controller - No Action]
    UserReleasedEarly -- No (3.0s Reached) --> StopPhoneSiren[Invoke NativeAlarmService.stopActiveAlarm]
    StopPhoneSiren --> ConstructReset[Construct 'RESET' SMS Command]
    ConstructReset --> SendSMS[Send SMS to Panel]
    SendSMS --> LogReset[(Log in command_log & audit_logs)]
    SendSMS --> ClearAlarmState[Clear Local Active Siren & Pending Alarms]
```

---

## 7. Flow 7: Incoming Alarm Trigger & Emergency Response

```mermaid
flowchart TD
    HardwareBreach([Sensor / Zone Breached on Site]) --> PanelDispatches[Panel Sends SMS: 'DIGITALS ALERT:...']
    PanelDispatches --> AndroidReceives[Android OS Telephony Receives Broadcast]
    AndroidReceives --> BackgroundCheck{App State?}
    
    BackgroundCheck -- In Foreground --> FgParser[processIncomingSms Foreground Path]
    BackgroundCheck -- In Background / Locked --> BgReceiver[SmsBackgroundHelper Background Engine]
    
    BgReceiver --> WakeLock[Acquire Device WakeLock]
    WakeLock --> LaunchLockScreen[Launch Native LockScreenAlertActivity over Lockscreen]
    LaunchLockScreen --> SoundSiren[Start High-Priority Audio Siren & Continuous Vibration]
    
    FgParser --> ShowFgDialog[Display Urgent Full-Screen Emergency Modal]
    ShowFgDialog --> SoundSiren
    
    SoundSiren --> ParsePayload[Parse Operator, Event Type, Breached Zone, Timestamp]
    ParsePayload --> SaveAlert[(Insert Record into alarm_trigger Table)]
    SaveAlert --> MatchZone[(Match Breached Zone in zone_master & Set Alarm Flag)]
    MatchZone --> UserActionAlert{User Response}
    
    UserActionAlert -- Click 'Acknowledge' --> StopSiren[Stop Siren & Vibration]
    StopSiren --> UpdateAck[(Update isAcknowledged = 1 in DB)]
    UpdateAck --> ViewBreach[Navigate to Alarms Screen for Audit Review]
    
    UserActionAlert -- Click 'Reset Panel' --> ExecReset[Trigger Flow 6: System Reset]
```

---

## 8. Flow 8: Device Health & Hardware Diagnostics Query

```mermaid
flowchart TD
    HealthTab([Health Screen Opened]) --> ClickRefresh[Click 'Check Status' or Pull to Refresh]
    ClickRefresh --> BuildStatusCmd[Construct 'STATUS' Command]
    BuildStatusCmd --> SendSMS[Send SMS via SimSmsService]
    SendSMS --> LogCommand[(Log Command in command_log)]
    SendSMS --> ShowLoadingIndicator[Show Refreshing Shimmer on Device Card]
    ShowLoadingIndicator --> AwaitStatusSMS{Panel Responds with Status SMS?}
    AwaitStatusSMS -- No / Carrier Delay --> TimeoutNotice[Shimmer Times Out After 60s]
    AwaitStatusSMS -- Yes --> InterceptSMS[SmsRouter Matches SmsCategory.healthStatus]
    InterceptSMS --> ParseTelemetry[parseSmsResponse Extracts Mains, Battery, Signal, Zones]
    ParseTelemetry --> InsertStatus[(Insert Record into device_status Table)]
    InsertStatus --> UpdateZoneIntegrity[(Update Wired & RF Zone States in zone_master)]
    UpdateZoneIntegrity --> NotifyCubit[DeviceStatusCubit Re-emits State]
    NotifyCubit --> RebuildHealthUI[UI Updates Battery Level, Mains Icon, and GSM Bars]
```

---

## 9. Flow 9: Zone Configuration & Property Setup

```mermaid
flowchart TD
    SiteSettings([Site Settings Details Screen]) --> ClickZoneSettings[Click 'Zone Settings' Card]
    ClickZoneSettings --> ZoneMenu[Zone Settings Menu]
    ZoneMenu --> SelectOption{Choose Action}
    
    SelectOption -- Zone Labels --> OpenZoneLabels[Open Zones List]
    OpenZoneLabels --> SelectZone[Select Specific Zone]
    SelectZone --> InputLabel[Enter Custom Label e.g. 'Back Yard PIR']
    InputLabel --> ClickUpdateLabel[Click 'Update Label']
    ClickUpdateLabel --> SendLabelSMS[Send 'LABEL <zoneIndex>,<label>' SMS]
    SendLabelSMS --> AwaitLabelConfirm{Panel Responds 'ZONE LABEL CHANGED'?}
    AwaitLabelConfirm -- Yes --> UpdateZoneDB[(Update zone_label in zone_master)]
    UpdateZoneDB --> ShowLabelSuccess[Show Success Feedback]
    
    SelectOption -- Zone Properties --> OpenPropConfig[Open Zone Property Screen]
    OpenPropConfig --> SelectMode[Select Mode: Instant | Delay | Fire | Tilt | Vibration]
    SelectMode --> SelectResponseTime[Select Loop Response Time Code]
    SelectResponseTime --> ClickSaveProp[Click 'Save Configuration']
    ClickSaveProp --> SendPropSMS[Send 'ZONE <configCode>' SMS]
    SendPropSMS --> AwaitPropConfirm{Panel Responds 'ZONE PROPERTY CHANGED'?}
    AwaitPropConfirm -- Yes --> UpdatePropDB[(Update zone_property_config Table)]
    UpdatePropDB --> ShowPropSuccess[Show Success Feedback]
```

---

## 10. Flow 10: Panel User (USP) Synchronization

```mermaid
flowchart TD
    SiteSettings([Site Settings Details Screen]) --> ClickPanelUsers[Click 'Panel Users' Card]
    ClickPanelUsers --> LoadUserList[Load 50 User Slots from panel_users Table]
    LoadUserList --> DisplaySlots[Display Slots 00 to 49 in Groups of 5]
    DisplaySlots --> UserActionUSP{Choose Action}
    
    UserActionUSP -- Edit User Slot --> TapSlot[Tap Specific User Slot]
    TapSlot --> EditModal[Enter User Name, Mobile Phone, User Type, Group]
    EditModal --> SaveLocal[(Update Slot in panel_users Table)]
    SaveLocal --> PromptSync[Prompt: 'Send USP Update to Panel?']
    PromptSync -- Yes --> CalcWindow[Calculate Window Code e.g. Slot 07 -> Code '05']
    CalcWindow --> BuildUSP[Encode 5 Users into 'USP <codeIndex>,<u1>%<u2>%...' Payload]
    BuildUSP --> SendUSPSMS[Send USP SMS to Panel]
    SendUSPSMS --> AwaitUSPResp{Panel Confirms USP SMS?}
    AwaitUSPResp -- Yes --> RecordWindow[(Record slot mapping in panel_user_code_window_map)]
    RecordWindow --> HighlightUpdated[Highlight Updated Group with Timestamp in UI]
    
    UserActionUSP -- Fetch All Users --> ClickTestAll[Click 'Fetch All Users From Panel']
    ClickTestAll --> WarningPrompt[Confirm Warning: 'This will dispatch 10 SMS messages']
    WarningPrompt -- Confirm --> DispatchBatch[Dispatch 'TEST USP 00' ... 'TEST USP 45' sequentially]
```

---

## 11. Flow 11: Site Deletion

```mermaid
flowchart TD
    DevicesScreen([Devices Screen]) --> SwipeOrMenu[Tap Device Settings More Menu]
    SwipeOrMenu --> ClickDelete[Click 'Delete Device']
    ClickDelete --> ConfirmDialog1[Show Warning Dialog: 'Permanent Action']
    ConfirmDialog1 -- Cancel --> EndDelete[Abort Deletion]
    ConfirmDialog1 -- Confirm --> OpenAuth[Open AuthGateway]
    OpenAuth --> VerifyAuth{Biometric or Master PIN Valid?}
    VerifyAuth -- No --> EndDelete
    VerifyAuth -- Yes --> CascadeDelete[(Execute SQLite Cascade Delete on site_id)]
    CascadeDelete --> PurgeStatus[(Delete device_status records)]
    CascadeDelete --> PurgeZones[(Delete zone_master records)]
    CascadeDelete --> PurgeUsers[(Delete panel_users records)]
    CascadeDelete --> PurgeSite[(Delete site_master record)]
    PurgeSite --> NotifySiteCubit[SiteCubit reloads sites]
    NotifySiteCubit --> ShowDeleteToast[Show 'Device deleted successfully' Banner]
```
