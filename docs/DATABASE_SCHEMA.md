# DI-CQUR: Database Schema Specification

Managed via SQLite database `di_cqur_database.db` (Schema Version 21). PRAGMA foreign_keys = ON.

---

## 1. Relational Tables Overview
1. **site_master**: Primary registered alarm panel sites (id, site_name, sim_number UNIQUE, panel_pin, sms_protocol_type, number_of_zone, is_enable).
2. **zone_master**: Sensor loops per site (id, site_id FK, zone_index, zone_name, zone_label, zone_rf_label, is_active, is_rf_active, UNIQUE(site_id, zone_index)).
3. **panel_users**: Authorized phone slots on panel (id, panel_sim_number, code_id, name, phone_no, user_type, userTypeIndex, UNIQUE(panel_sim_number, code_id)).
4. **panel_code_window_map**: Sliding window mapping for panel users (UNIQUE(panel_sim_number, get_code)).
5. **device_status**: Historical telemetry (mains_power, solar_power, battery, signal, system_status, wired_status, rf_status, received_at).
6. **alarm_trigger**: Emergency breach log (phoneNumber, alertType, dateTime, operator, eventType, message, isAcknowledged).
7. **command_log**: Informational SMS commands (phoneNo, command, sent_at, status).
8. **action_log**: Critical control operations (Arm, Disarm, Panic, Reset, Passcode changes).
9. **audit_log**: System-level audit trail.
10. **biometric_setting**: Master passcode and biometric toggle.
11. **sim_detail**: Dual-SIM active selection (user_id, subscription_id, slot_index, number).
12. **sync_log**: Asynchronous command confirmation tracking.
13. **users**: Master operator profile (name, email, mobile).
14. **dial_count**: Site emergency dial retries.
15. **settings**: App key-value preferences.
16. **zone_status**: Zone loop enabled check.
17. **zone_property_config**: Sensor property assignments per zone.
18. **external_zone_master**: External alarm zones per site (external_zone_index, optional zone_index, zone_label, zone_message, updated_at).
