# DATABASE SCHEMA SPECIFICATION
## Project Name: DI-CQUR (Offline Alarm Panel Control via SMS)
**Document Version:** 1.0.0  
**Date:** September 2026  
**Database Engine:** SQLite (via `sqflite`)  
**Database File:** `di_cqur_database.db`  
**Current Schema Version:** 16  

---

## 1. Entity-Relationship Diagram (ERD)

```mermaid
erDiagram
    USERS ||--o{ PANEL_USERS : "provisions"
    USERS ||--o{ DEVICE_STATUS : "monitors"
    SITE_MASTER ||--o{ DEVICE_STATUS : "reports"
    SITE_MASTER ||--o{ ZONE_MASTER : "contains"
    SITE_MASTER ||--o{ ZONE_PROPERTY_CONFIG : "configures"
    SITE_MASTER ||--o{ ZONE_STATUS : "tracks"
    SITE_MASTER ||--o{ ALARM_TRIGGER : "records"
    SITE_MASTER ||--o{ AUDIT_LOGS : "logs"
    SITE_MASTER ||--o{ COMMAND_LOG : "transmits"
    SITE_MASTER ||--o{ PANEL_USER_WINDOW_MAP : "indexes"

    USERS {
        int id PK
        string name
        string email
        string phone
        string role
        string created_at
    }

    SITE_MASTER {
        int id PK
        string site_name
        string address
        string panel_type
        string panel_model
        string panel_user_id
        string sim_number UK
        string sms_protocol_type
        string panel_pin
        string time_zone
        string business_hours
        string contact_person_details
        string number_of_zone
        string created_at
        real latitude
        real longitude
        int is_enable
    }

    ZONE_MASTER {
        int id PK
        int site_id FK
        int zone_index
        string zone_name
        string zone_label
        string zone_rf_label
        string zone_message
        int is_active
        int is_rf_active
    }

    ZONE_PROPERTY_CONFIG {
        int id PK
        int site_id FK
        int zone_index
        int zone_mode
        int rf_zone_mode
        int response_time
        int zone_type
        int rf_zone_type
    }

    PANEL_USERS {
        int id PK
        string user_id FK
        int code_id
        string panel_sim_number
        string name
        string phone_no
        string user_type
        int userTypeIndex
        string receiver_group
        int isActive
        string created_at
    }

    PANEL_USER_WINDOW_MAP {
        int id PK
        string panel_sim_number
        int getCode
        int slot0_user_id
        int slot1_user_id
        int slot2_user_id
        int slot3_user_id
        int slot4_user_id
        string updated_at
    }

    DEVICE_STATUS {
        int id PK
        int user_id
        string phone_no
        string mains_power
        string solar_power
        string battery
        string signal
        string system_status
        string wired_status
        string rf_status
        string wired_alarm
        string rf_alarm
        string ext_alarm
        string received_at
    }

    ALARM_TRIGGER {
        int id PK
        string phone_number
        string alert_type
        string date_time
        string operator
        string event_type
        string message
        int is_acknowledged
        string is_request_reset
    }

    COMMAND_LOG {
        int id PK
        int user_id
        string phone_no
        string command
        string sent_at
        string status
    }

    AUDIT_LOGS {
        int id PK
        string timestamp
        int site_id FK
        string site_name
        int user_id
        string user_name
        string sms_command_text
        string sms_response_text
        string command_status
        string action_type
        string remark
    }
```

---

## 2. Table-by-Table Schema Definitions

### 2.1 `users` Table
Stores registered local application users and administrative profiles.
```sql
CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    email TEXT,
    phone TEXT,
    role TEXT DEFAULT 'user',
    created_at TEXT NOT NULL
);
```

### 2.2 `site_master` Table
The primary entity representing physical alarm panel installations.
```sql
CREATE TABLE site_master (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    site_name TEXT NOT NULL,
    address TEXT,
    panel_type TEXT,
    panel_model TEXT,
    panel_user_id TEXT DEFAULT '',
    sim_number TEXT NOT NULL UNIQUE,
    sms_protocol_type TEXT NOT NULL,  -- 'None', 'Passcode', 'ID-Passcode'
    panel_pin TEXT NOT NULL,
    time_zone TEXT,
    business_hours TEXT,
    contact_person_details TEXT,
    number_of_zone TEXT,
    created_at TEXT NOT NULL,
    latitude REAL DEFAULT 0.0,
    longitude REAL DEFAULT 0.0,
    is_enable INTEGER NOT NULL DEFAULT 1
);
```

### 2.3 `zone_master` Table
Defines zone names, labels, and active flags for wired and wireless loops.
```sql
CREATE TABLE zone_master (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    site_id INTEGER NOT NULL,
    zone_index INTEGER NOT NULL,
    zone_name TEXT,
    zone_label TEXT,
    zone_rf_label TEXT,
    zone_message TEXT,
    is_active INTEGER NOT NULL DEFAULT 0,
    is_rf_active INTEGER NOT NULL DEFAULT 0,
    UNIQUE(site_id, zone_index),
    FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE CASCADE
);
```

### 2.4 `zone_property_config` Table
Maintains detailed loop parameters, response times, and sensor trigger behaviors.
```sql
CREATE TABLE zone_property_config (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    site_id INTEGER NOT NULL,
    zone_index INTEGER NOT NULL,
    zone_mode INTEGER,       -- 0=Disabled, 1=Instant, 2=Delay, 3=Fire, 5=Tilt, 6=Vib, 7=Tilt+Vib
    rf_zone_mode INTEGER,
    response_time INTEGER,  -- Loop response speed code
    zone_type INTEGER,
    rf_zone_type INTEGER,
    UNIQUE(site_id, zone_index),
    FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE CASCADE
);
```

### 2.5 `zone_status` Table
Real-time operational cache of current zone physical states.
```sql
CREATE TABLE zone_status (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    site_id INTEGER NOT NULL,
    zone_number INTEGER NOT NULL,
    zone_name TEXT,
    is_open INTEGER NOT NULL DEFAULT 0,
    is_bypassed INTEGER NOT NULL DEFAULT 0,
    is_alarm INTEGER NOT NULL DEFAULT 0,
    last_updated TEXT NOT NULL,
    FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE CASCADE
);
```

### 2.6 `panel_users` Table
Directory of up to 50 user phone numbers programmed into the panel microcontroller.
```sql
CREATE TABLE panel_users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id TEXT,
    code_id INTEGER NOT NULL,         -- Slot index (0 to 49)
    panel_sim_number TEXT NOT NULL,
    name TEXT,
    phone_no TEXT NOT NULL,
    user_type TEXT,
    userTypeIndex INTEGER,
    receiver_group TEXT,
    isActive INTEGER DEFAULT 1,
    created_at TEXT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    UNIQUE (panel_sim_number, code_id)
);
```

### 2.7 `panel_user_code_window_map` Table
Tracks 5-slot window sync blocks (00, 05, 10, ... 45) to ensure reliable USP sync tracking.
```sql
CREATE TABLE panel_user_code_window_map (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    panel_sim_number TEXT NOT NULL,
    getCode INTEGER NOT NULL,
    slot0_user_id INTEGER,
    slot1_user_id INTEGER,
    slot2_user_id INTEGER,
    slot3_user_id INTEGER,
    slot4_user_id INTEGER,
    updated_at TEXT NOT NULL,
    UNIQUE (panel_sim_number, getCode)
);
```

### 2.8 `device_status` Table
Stores parsed diagnostic telemetry snapshots from `STATUS` queries.
```sql
CREATE TABLE device_status (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER,
    phone_no TEXT NOT NULL,
    mains_power TEXT,
    solar_power TEXT,
    battery TEXT,
    signal TEXT,
    system_status TEXT,
    wired_status TEXT,
    rf_status TEXT,
    wired_alarm TEXT,
    rf_alarm TEXT,
    ext_alarm TEXT,
    received_at TEXT NOT NULL
);
```

### 2.9 `alarm_trigger` Table
Persistent audit log of all incoming breach alerts and panic signals.
```sql
CREATE TABLE alarm_trigger (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    phone_number TEXT NOT NULL,
    alert_type TEXT NOT NULL,
    date_time TEXT NOT NULL,
    operator TEXT,
    event_type TEXT,
    message TEXT,
    is_acknowledged INTEGER DEFAULT 0,
    is_request_reset TEXT DEFAULT ''
);
```

### 2.10 `command_log` & `action_log` Tables
Low-level technical logs of all raw outgoing and incoming SMS packets.
```sql
CREATE TABLE command_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER,
    phone_no TEXT NOT NULL,
    command TEXT NOT NULL,
    sent_at TEXT NOT NULL,
    status TEXT NOT NULL  -- 'SEND', 'Received', 'SKIPPED: no permission', 'IGNORED'
);

CREATE TABLE action_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER,
    phone_no TEXT NOT NULL,
    command TEXT NOT NULL,
    sent_at TEXT NOT NULL,
    status TEXT NOT NULL
);
```

### 2.11 `audit_logs` Table
Business-level audit trail for administrative tracking and incident reporting.
```sql
CREATE TABLE audit_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    timestamp TEXT NOT NULL,
    site_id INTEGER,
    site_name TEXT NOT NULL,
    user_id INTEGER,
    user_name TEXT NOT NULL,
    sms_command_text TEXT NOT NULL,
    sms_response_text TEXT,
    command_status TEXT NOT NULL, -- 'Success', 'Failed', 'Pending'
    action_type TEXT NOT NULL,    -- 'SMS', 'Command', 'Update', 'Delete'
    remark TEXT,
    FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE SET NULL
);
```

### 2.12 Supporting App Settings Tables
```sql
CREATE TABLE settings (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    key TEXT NOT NULL UNIQUE,
    value TEXT NOT NULL
);

CREATE TABLE biometric_setting (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER,
    is_enabled INTEGER DEFAULT 0,
    passcode TEXT
);

CREATE TABLE sim_detail (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER,
    sim_number TEXT,
    carrier_name TEXT,
    subscription_id INTEGER
);

CREATE TABLE dial_count (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    site_id INTEGER NOT NULL,
    retry_count INTEGER NOT NULL DEFAULT 3,
    FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE CASCADE
);

CREATE TABLE sync_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    site_id INTEGER NOT NULL,
    sync_type TEXT NOT NULL,
    last_synced_at TEXT NOT NULL,
    status TEXT NOT NULL,
    FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE CASCADE
);
```

---

## 3. Database Migration History

| Version | Migration Summary & Schema Alterations |
| :---: | :--- |
| **v1 - v8** | Initial baseline tables: `users`, `site_master`, `device_status`, `command_log`. |
| **v9** | Added `panel_user_code_window_map` and added `UNIQUE(panel_sim_number, code_id)` on `panel_users`. |
| **v10** | Table recreation migration adding `UNIQUE(site_id, zone_index)` on `zone_master`. |
| **v12** | Added `zone_rf_label TEXT` column to `zone_master`. |
| **v13** | Added `is_rf_active INTEGER NOT NULL DEFAULT 0` column to `zone_master`. |
| **v14 - v15**| Added `wired_status` and `rf_status` columns to `device_status`. |
| **v16** | Created dedicated `action_log` table for segregating state change actions from queries. |
