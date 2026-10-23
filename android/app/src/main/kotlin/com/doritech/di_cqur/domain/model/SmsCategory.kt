package com.doritech.di_cqur.domain.model

/**
 * Categorization enum for incoming native SMS messages.
 */
enum class SmsCategory {
    ALARM_EVENT,
    STATUS_REPORT,
    SYSTEM_RESET,
    OTHER
}
