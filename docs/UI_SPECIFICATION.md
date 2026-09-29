# DI-CQUR: UI Specification & Design System Document

> [!IMPORTANT]
> **Zero UI Change Policy**: All screens, layouts, typography, border radii, shadows, cards, bottom bars, dialogs, and animations must visually match the existing implementation with 100% precision.

---

## 1. Design Tokens & Foundations
- **Primary Color**: Light `#0A66C2` / Dark `#38BDF8`
- **Surface Color**: Light `#FFFFFF` / Dark `#1E293B`
- **Background**: Light `#F8FAFC` / Dark `#0F172A`
- **Status Colors**: Armed Green `#10B981`, Panic Red `#EF4444`, Silent Orange `#F59E0B`, Low Battery `#DC2626`
- **Typography**: Headings use Montserrat (600/700/900 weight); body uses Inter (400/500/600).
- **Card Border Radius**: Standard 22px rounded corners with subtle shadow.

---

## 2. Navigation Shell Anatomy (4 Bottom Tabs)
- **Tab 0: Devices**: Site cards with Armed/Disarmed badges, quick telemetry pills, 3-dots popup menu, Add Device FAB.
- **Tab 1: Alarms**: Active unacknowledged alerts, red breach banners, Reset & Acknowledge button, Secure empty state.
- **Tab 2: Health**: AC Mains, Solar voltage, Battery %, GSM RSSI signal bars, sensor loop counts, Priority ranking.
- **Tab 3: Settings**: Dual-SIM switcher sheet, Master profile, Biometric toggle, Command logs with Excel export, CSV backup.

---

## 3. Key Widget Specifications
- **DeviceCardView**: 22px radius, left security badge, site title, SIM subtitle, telemetry pills, scale-on-press animation.
- **HoldActionButton**: Large circular button with 3000ms radial sweep progress ring and heavy haptic on trigger.
- **ToggleView**: Animated pill switch with lock icon thumb and circular loading indicator during sync.
