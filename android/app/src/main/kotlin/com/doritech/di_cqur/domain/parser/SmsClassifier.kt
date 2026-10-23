package com.doritech.di_cqur.domain.parser

import com.doritech.di_cqur.domain.model.SmsCategory

/**
 * Pure Domain classifier for incoming native SMS messages.
 */
object SmsClassifier {

    fun classify(body: String): SmsCategory {
        if (body.isBlank()) return SmsCategory.OTHER

        val lower = body.lowercase()

        if (isReset(lower)) {
            return SmsCategory.SYSTEM_RESET
        }

        if (isStatusReport(lower)) {
            return SmsCategory.STATUS_REPORT
        }

        if (isAlert(lower)) {
            return SmsCategory.ALARM_EVENT
        }

        return SmsCategory.OTHER
    }

    private fun isReset(lower: String): Boolean {
        return lower.contains("system reset") ||
                (lower.contains("reset") && (lower.contains("digitals alert") || lower.contains("system") || lower.contains("panel") || lower.contains("cqur")))
    }

    private fun isAlert(lower: String): Boolean {
        if (lower.contains("reset")) return false

        // Check explicit alarm keywords
        val hasAlarmKeyword = lower.contains("alarm") ||
                lower.contains("burglar") ||
                lower.contains("burglary") ||
                lower.contains("panic") ||
                lower.contains("fire") ||
                lower.contains("intrusion") ||
                lower.contains("tamper") ||
                lower.contains("breach")

        if (hasAlarmKeyword.not()) return false

        // Exclude lines that are part of a routine status telemetry report where alarm fields are normal/clear
        val isNormalStatusField = lower.contains("wired alarm: normal") ||
                lower.contains("wired alarm: ok") ||
                lower.contains("wired alarm: none") ||
                lower.contains("rf alarm: normal") ||
                lower.contains("rf alarm: ok") ||
                lower.contains("rf alarm: none") ||
                lower.contains("ext alarm: normal") ||
                lower.contains("ext alarm: ok") ||
                lower.contains("ext alarm: none")

        if (isNormalStatusField && lower.contains("->").not() && lower.contains("burglar").not() && lower.contains("panic").not() && lower.contains("fire").not()) {
            return false
        }

        return true
    }

    private fun isStatusReport(lower: String): Boolean {
        if (lower.contains("reset")) return false

        // Status report contains key telemetry indicators
        val hasStatusKeywords = lower.contains("mains power") ||
                lower.contains("mains:") ||
                (lower.contains("mains") && lower.contains("power")) ||
                lower.contains("solar power") ||
                lower.contains("battery:") ||
                lower.contains("battery") ||
                lower.contains("signal:") ||
                lower.contains("signal") ||
                lower.contains("system:") ||
                lower.contains("system status") ||
                lower.contains("wired status") ||
                lower.contains("rf status") ||
                lower.contains("wired zone") ||
                lower.contains("rf zone")

        // Ensure it's not an active alarm event that happens to contain status fields
        val isAlarmEvent = lower.contains("->") || lower.contains("burglar") || lower.contains("panic") || lower.contains("fire alarm")

        return hasStatusKeywords && isAlarmEvent.not()
    }
}

