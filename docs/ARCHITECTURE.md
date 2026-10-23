# DI-CQUR: System Architecture Blueprint

This document defines the modernized Feature-First Clean Architecture for the new project.

---

## 1. Architectural Layers
- **Presentation Layer**: 100% identical UI widgets, custom scaffolds, bottom navigation bar, and animations.
- **Routing Layer**: GoRouter with StatefulShellRoute.indexedStack preserving 4 bottom tabs.
- **State Management Layer**: 100% BLoC/Cubit pattern with clean immutable states.
- **Dependency Injection**: get_it service locator registering singletons, repositories, and cubits.
- **Data Layer**: Repositories abstracting SQLite (di_cqur_database.db v16) and SharedPreferences.
- **Native Android Layer (Modern Kotlin)**:
  - SmsReceiver.kt: goAsync + Coroutines non-blocking SQLite check (eliminates ANR).
  - LockScreenAlertActivity.kt: AudioAttributes.USAGE_ALARM siren + keyguard wakeup.
  - SimSmsHandler.kt: Idiomatic SubscriptionManager dual-SIM SMS dispatch.
  - SiteLookupHelper.kt: Resource-safe .use { } SQLite queries.
  - NotificationHelper.kt: Modern NotificationCompat high-priority channel.
  - MainActivity.kt: Clean Kotlin FlutterFragmentActivity with MethodChannels.

---

## 2. Directory Layout (Feature-First)
```
lib/
├── core/
│   ├── constants/
│   ├── database/
│   ├── di/ (get_it)
│   ├── protocol/ (SMS parser & builder)
│   ├── router/ (go_router)
│   ├── services/
│   ├── theme/
│   └── utils/
├── features/
│   ├── auth/
│   ├── devices/
│   ├── control_panel/
│   ├── alarms/
│   ├── health/
│   ├── panel_users/
│   ├── zones/
│   ├── command_logs/
│   └── settings/
└── main.dart
```
