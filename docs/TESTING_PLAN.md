# DI-CQUR: Comprehensive Testing Plan

This document outlines the testing strategy, mock telephony harness, and QA verification matrix.

---

## 1. Testing Strategy
- **Unit Tests**: Pure Dart tests for SMS protocol parser, command builders, phone number normalizer, and sliding window USP reader.
- **Cubit Tests**: bloc_test tests for ControlCubit, AlarmCubit, and SyncTimeCubit.
- **Database Tests**: sqflite_common_ffi tests for cascade deletes, unique constraints, and v1-v16 migrations.
- **Mock Telephony Loopback**: Simulated in-memory panel responses to test 100% of UI without physical SIM cards.
- **Native Android Tests**: Unit & instrumentation tests for SmsReceiver, SimSmsHandler, and SiteLookupHelper.
- **Manual Hardware QA Matrix**: SIM swap, low battery, siren DND bypass, lockscreen wakeup, 3s hold buttons.
