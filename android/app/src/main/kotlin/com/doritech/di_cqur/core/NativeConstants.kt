package com.doritech.di_cqur.core

/**
 * Centralized constants for native Android Kotlin components.
 */
object NativeConstants {
    const val DB_NAME = "app_database.db"

    // Notification Channels
    const val ALARM_CHANNEL_ID = "alert_channel_v5"
    const val STATUS_CHANNEL_ID = "panel_status_channel_v1"
    const val ALARM_NOTIFICATION_ID = 1001
    const val COMMAND_NOTIFICATION_ID = 2002
    const val STATUS_NOTIFICATION_START_ID = 4000
    const val STATUS_NOTIFICATION_END_ID = 4999

    // Intent Actions
    const val ACTION_SCHEDULE_RETRY = "com.doritech.di_cqur.sms.ACTION_SCHEDULE_RETRY"
    const val ACTION_TIMEOUT_CHECK = "com.doritech.di_cqur.sms.ACTION_TIMEOUT_CHECK"
    const val ACTION_CANCEL_PANEL = "com.doritech.di_cqur.sms.ACTION_CANCEL_PANEL"
    const val ACTION_CHECK_ALL = "com.doritech.di_cqur.sms.ACTION_CHECK_ALL"

    // Intent Extras
    const val EXTRA_PANEL_ID = "extra_panel_id"
    const val EXTRA_COMMAND_ID = "extra_command_id"

    // Default Timeouts
    const val DEFAULT_RESPONSE_TIMEOUT_MS = 20000L
}
