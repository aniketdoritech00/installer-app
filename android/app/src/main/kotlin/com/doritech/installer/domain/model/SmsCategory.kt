package com.doritech.installer.domain.model

/**
 * Categorization enum for incoming native SMS messages.
 */
enum class SmsCategory {
    ALARM_EVENT,
    ZONE_FAULT,
    STATUS_REPORT,
    SYSTEM_RESET,
    OTHER
}
