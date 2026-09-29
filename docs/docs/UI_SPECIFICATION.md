# UI & DESIGN SYSTEM SPECIFICATION
## Project Name: DI-CQUR (Offline Alarm Panel Control via SMS)
**Document Version:** 1.0.0  
**Date:** September 2026  
**Status:** UI/UX Specification  

---

## 1. Design Philosophy & System Tokens

The DI-CQUR user interface is engineered around high visual contrast, immediate operational clarity, and ergonomic safety under high-stress emergency conditions.

### 1.1 Color Palette

#### Dark Mode (Default / Security Operations Center Theme)
| Token Name | Hex Code | Purpose & Usage |
| :--- | :--- | :--- |
| `scaffoldBackground` | `#0D1117` | Deep dark slate canvas background. |
| `surfaceBackground` | `#161B22` | Card, container, and sheet elevated background. |
| `surfaceBorder` | `#30363D` | 1px border around cards and interactive tiles. |
| `primary` | `#2563EB` | Royal blue for active links, buttons, and navigation indicators. |
| `primaryGlow` | `rgba(37, 99, 235, 0.15)` | Ambient glowing background behind hero icons. |
| `statusSecure` | `#10B981` | Emerald green: Armed, Normal battery, AC power available, OK status. |
| `statusWarning` | `#F59E0B` | Amber orange: Disarmed, Moderate battery, Pending timeouts, Warnings. |
| `statusCritical` | `#EF4444` | Crimson red: Active Alarm breach, Panic triggered, AC power failure. |
| `statusReset` | `#8B5CF6` | Vivid purple: System Reset hold action button. |
| `textPrimary` | `#F3F4F6` | High-emphasis headers and primary text labels. |
| `textSecondary` | `#9CA3AF` | Medium-emphasis sub-labels, metadata, timestamps. |
| `textMuted` | `#6B7280` | Low-emphasis placeholder text, disabled actions. |

#### Light Mode (Daytime Inspection Theme)
| Token Name | Hex Code | Purpose & Usage |
| :--- | :--- | :--- |
| `scaffoldBackground` | `#F8FAFC` | Off-white / cool grey background. |
| `surfaceBackground` | `#FFFFFF` | Crisp white elevated card surface. |
| `surfaceBorder` | `#E2E8F0` | Subtle grey separator borders. |
| `primary` | `#1D4ED8` | High-contrast primary deep blue. |
| `textPrimary` | `#0F172A` | Jet black high-contrast headers. |
| `textSecondary` | `#475569` | Slate grey subtitles. |

---

### 1.2 Typography Hierarchy
Font Family: **Inter / Roboto / System San Francisco**

| Style Token | Size (sp) | Weight | Letter Spacing | Purpose |
| :--- | :---: | :---: | :---: | :--- |
| `DisplayLarge` | 28 | Bold (700) | -0.5px | Splash branding, hero metrics |
| `HeadlineMedium` | 22 | SemiBold (600) | -0.25px | Screen titles, Site names |
| `TitleMedium` | 16 | SemiBold (600) | 0.0px | Card titles, Switch labels |
| `BodyLarge` | 14 | Regular (400) | 0.15px | Primary card content, form input text |
| `BodySmall` | 12 | Regular (400) | 0.25px | Subtitles, timestamps, battery indicators |
| `LabelSmall` | 10 | Medium (500) | 0.5px | Status badges, protocol chips |

---

### 1.3 Card & Container Metrics
- **Card Corner Radius**: `18.0` dp (Primary containers), `12.0` dp (Buttons and chips).
- **Elevation / Shadows**:
  - Dark Mode: Flat surfaces with `1px` border (`#30363D`) and soft ambient blur (`blurRadius: 16, spreadRadius: 0, color: rgba(0,0,0,0.4)`).
  - Light Mode: Drop shadow (`offset: (0, 4), blurRadius: 12, color: rgba(0,0,0,0.06)`).
- **Padding Standards**: Screen edge padding: `16.0` dp; Card internal padding: `16.0` to `20.0` dp; List item spacing: `12.0` dp.

---

## 2. Screen-by-Screen UI Specifications

### Screen 1: Splash & Initial Launch (`views/splash.dart`)
- **Layout**: Centered branding container on solid dark canvas.
- **Visuals**:
  - Animated DI-CQUR shield logo with subtle pulse effect.
  - Title: "DI-CQUR" with subtitle "Offline Security Panel Control".
  - Bottom: Animated loading dots / progress indicator.
  - Version info string anchored at bottom (`v1.0.1+1`).
- **Interaction**:
  - Automatically queries initial alert intent from Android method channel.
  - Navigates to `AuthGateway` or `UserRegisterUpdate` upon permission check completion.

---

### Screen 2: Passcode & Biometric Screen (`views/passcode_screen.dart`, `biometric_authentication.dart`)
- **Header**: Lock icon inside glowing circular container, Title "Enter Passcode", Subtitle "Please enter your 4-digit security PIN".
- **PIN Indicator**: Row of 4 circular dots (Grey outlined when empty, Glowing blue filled when typed).
- **Numerical Keypad**:
  - Grid 3x4 of circular buttons (1 to 9, Biometric icon at bottom-left, 0 at center, Backspace icon at bottom-right).
  - Haptic feedback on each button touch (`HapticFeedback.selectionClick`).
- **Error State**:
  - If incorrect: 4 dots flash red, keypad shakes horizontally, displays "Incorrect PIN. Try again".

---

### Screen 3: Main Dashboard Container (`views/main_screen.dart`)
- **Scaffold**: Full-height scaffold with docked custom floating navigation bar at bottom.
- **Bottom Navigation Bar (`CustomBottomNavigationBar`)**:
  - 4 tabs with icons and micro-animations:
    1. **Devices** (`Icons.devices_rounded`) - Tab 0
    2. **Alarms** (`Icons.notifications_active_rounded`) - Tab 1 (Includes red badge dot when unread alarms exist)
    3. **Health** (`Icons.health_and_safety_rounded`) - Tab 2
    4. **Settings** (`Icons.settings_rounded`) - Tab 3
  - Back Button Handling: Pressing back on non-zero tabs returns to Tab 0; pressing back on Tab 0 prompts "Exit App" confirmation dialog.

---

### Screen 4: Tab 0: Devices Screen (`ui/screens/devices/devices_screen.dart`)
- **Header**: "My Devices" title, Site count chip (e.g. "3 Active Sites"), Add Device (+) Floating Action Button.
- **Device Card (`DeviceCardView`)**:
  - Container with rounded corners (`18dp`) and border.
  - Top Row: Site Name (bold, 18sp), Status Chip (`Armed` in green, `Disarmed` in amber, `Pending...` with rotating spinner).
  - Middle Row:
    - Address with location pin icon.
    - SIM Number badge with phone icon.
    - Protocol type pill (`Passcode` / `ID-Passcode`).
  - Bottom Row:
    - Arm/Disarm switch with immediate visual state.
    - Quick Action: Tap card opens `ControlScreen`.
    - More Options Menu (`Icons.more_vert`): Edit Device, Disable Device, Delete Device.

---

### Screen 5: Tab 1: Alarms Screen (`ui/screens/alarms/alarms_screen.dart`)
- **State A: System Secure (No Alerts)**:
  - Centered illustration: Large green shield checkmark (`Icons.verified_user_rounded`).
  - Title: "Your System is Secure".
  - Subtitle: "No emergency alerts or unauthorized activities detected at this time."
- **State B: Active / Historical Breaches (`AlertsCardView`)**:
  - Chronological list of alert cards.
  - Card Header: Red pulsing warning icon (`Icons.warning_amber_rounded`), Event Type (e.g. "INTRUSION BURGLARY"), Time Ago badge ("5m ago").
  - Card Body: Breached Zone Name & Index (e.g. "Zone 04 - Server Room PIR"), Site Name, Panel SIM Number.
  - Action Row:
    - "Acknowledge" button (Marks alert acknowledged, stops mobile sound).
    - "Reset Panel" button (Hold-to-activate or direct navigation to Reset).

---

### Screen 6: Tab 2: Health Screen (`views/health.dart`, `ui/screens/health_details/`)
- **Categorized Sections**:
  1. **Critical Health (Red Accent)**: Sites with low backup battery.
  2. **Moderate Attention (Amber Accent)**: Sites running on battery (AC mains failed).
  3. **Normal Operating (Green Accent)**: All parameters healthy.
- **Health Telemetry Grid per Site**:
  - AC Mains Power: Plug icon with status (`OK` / `FAIL`).
  - Battery Health: Battery icon with color code (`NORMAL` in green, `LOW` in flashing red).
  - GSM Signal Strength: 5-bar cell tower indicator showing CSQ strength.
  - Solar Power: Sun icon with voltage status.
  - Wired / RF Loop status counters.
- **Refresh Action**: "Check Status" button sending live `STATUS` query.

---

### Screen 7: Tab 3: Settings Screen (`views/settings.dart`)
- **Header**: "Settings" title.
- **Section 1: Site Management**:
  - Tile 1: "Site Settings" (Navigates to panel configuration hub).
  - Tile 2: "Disabled Devices" (View and restore disabled panels).
- **Section 2: Account & Activity**:
  - Tile 3: "Update User" (Edit user profile credentials).
  - Tile 4: "Command Log" (Inspect raw SMS audit history).
  - Tile 5: "Audit Log" (View business audit records & export PDF).
- **Section 3: Security & Preferences**:
  - Tile 6: "Biometric Unlock" (Toggle switch).
  - Tile 7: "App Passcode" (Change 4-digit PIN).
  - Tile 8: "Default SIM Slot" (Opens SIM Selection Bottom Sheet).
  - Tile 9: "Theme" (Light / Dark / System radio selector).

---

### Screen 8: Control Operations Hub (`ui/screens/control_panel/control_screen.dart`)
- **Header Section**:
  - Site details banner with glowing shield icon.
  - Site Name, SIM Phone Number, Current System Status Badge (Armed / Disarmed).
- **Primary Control: Arm / Disarm Toggle**:
  - Large custom segmented switch.
  - Left: "ARM" (Green theme), Right: "DISARM" (Blue theme).
  - Animated thumb with loader spinner when command is pending (90s timeout).
- **Emergency Hold-to-Activate Actions (Side-by-Side Cards)**:
  - **Left Card: PANIC (Hold 3s)**:
    - Crimson red container, SOS horn icon.
    - Progress ring sweeps clockwise over 3.0 seconds as user presses and holds.
    - Release early cancels immediately; 3.0s triggers heavy haptic vibration and sends `PANIC` SMS.
  - **Right Card: RESET (Hold 3s)**:
    - Purple container, refresh/cancel horn icon.
    - Progress ring sweeps over 3.0 seconds.
    - Halts active mobile audio siren instantly and sends `RESET` SMS.
- **Secondary Controls**:
  - Silent Mode / Hooter toggle switch.
  - "Zone Settings" bottom sheet launcher.

---

### Screen 9: Site Settings Details Grid (`views/settings/site_settings_details.dart`)
- **Top Feature**: Full-width "Silent Mode" switch tile with real-time status and loader.
- **Settings Tile Grid (2 Columns, 140dp height per card)**:
  1. **Zone Settings** (Sensor icon, indigo accent): Configure zone labels and modes.
  2. **Panel Users** (People icon, teal accent): Manage 50 USP slots.
  3. **Dial Settings** (Dialpad icon, purple accent): Configure retry call counts.
  4. **Protection Mode** (Shield icon, blue accent): Change None/Passcode/ID-Passcode mode.
  5. **Passcode** (Lock reset icon, amber accent): Update panel 4-digit PIN.
  6. **Switches** (Toggle icon, emerald accent): Direct switch relay controls.
  7. **Sync Time** (Clock icon, cyan accent): Synchronize RTC clock.
  8. **Alarm Time** (Alarm horn icon, red accent): Configure siren duration.
  9. **Entry / Exit Delay** (Timer icon, pink accent): Configure delay times.
  10. **Command Log** (Terminal icon, grey accent): Site-specific SMS history.

---

### Screen 10: Panel Users Screen (`ui/screens/show_panel_user/show_panel_user_list.dart`)
- **Header**: Site name, Total programmed count (e.g. "12/50 Users Assigned").
- **Window Group Tabs / Badges**: Chunks of 5 (Users 00-04, 05-09, 10-14 ... 45-49).
- **User Slot Card**:
  - Slot Index Badge (e.g. `#03`).
  - User Name (or "Empty Slot" in italic grey).
  - Phone Number with mobile icon.
  - User Type Chip (`Admin`, `User`, `Guard`).
  - Receiver Group Chip (`Group 1`).
  - Tap slot opens editing modal with "Sync USP to Panel" action.
- **Bottom Action**: "Fetch All From Panel" button with multi-SMS warning prompt.

---

### Screen 11: Audit Logs Screen (`views/audit_logs_screen.dart`)
- **Top Controls**:
  - Search bar with clear button (filters across Site, User, Command text, Remarks).
  - Horizontal filter pills: Status (`All`, `Success`, `Failed`, `Pending`) and Action (`All`, `SMS`, `Command`, `Update`, `Delete`).
- **Audit Log Card**:
  - Header: Action type icon, Site Name, Relative timestamp ("10m ago").
  - Content Row: Command string sent, Response text received.
  - Footer: User who initiated the action, Status badge with color code.
  - Expandable detail view showing exact raw timestamp, message IDs, and system remarks.
- **Top Bar Action**: PDF Export button generating clean downloadable report.

---

## 3. Reusable Dialogs & Bottom Sheets

### 3.1 Auth Gateway Modal (`views/auth_gateway.dart`)
- Presented as bottom sheet or full modal when critical actions are triggered.
- Immediately attempts Biometric Prompt if enabled.
- If cancelled or unavailable, presents 4-digit PIN numpad.
- Closes and fires `onAuthSuccess()` callback upon valid authentication.

### 3.2 Confirmation Popup (`utils/app_confirmation_popup.dart`)
- Modal dialog with large colored warning icon.
- Bold Title (e.g., "Delete Site?").
- Descriptive message detailing irreversible consequences.
- Action Buttons: "Cancel" (Outlined neutral) and "Confirm / Delete" (Filled red/primary).

### 3.3 SIM Selection Bottom Sheet (`widget/site_settings/sim_selection_sheet.dart`)
- Displays all detected physical SIM cards.
- List items show Carrier Name (e.g. "Airtel", "Jio"), Slot Number ("SIM 1", "SIM 2"), and Subscription ID.
- Radio button selection persists choice into `AppPreferences.getSelectedSubId()`.
