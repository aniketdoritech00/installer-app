package com.doritech.installer.domain.parser

import com.doritech.installer.domain.model.SmsCategory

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

        if (isZoneFault(lower) || isHooterOpen(lower)) {
            return SmsCategory.ZONE_FAULT
        }

        if (isAlert(lower)) {
            return SmsCategory.ALARM_EVENT
        }

        if (isStatusReport(lower)) {
            return SmsCategory.STATUS_REPORT
        }

        return SmsCategory.OTHER
    }

    private fun isReset(lower: String): Boolean {
        return lower.contains("system reset") ||
                (lower.contains("reset") && (lower.contains("digitals alert") || lower.contains("system") || lower.contains("panel") || lower.contains("cqur")))
    }

    private fun isAlert(lower: String): Boolean {
        return AlarmMessageFormat.isFormattedAlarm(lower)
    }

    private fun isZoneFault(body: String): Boolean {
        val headerPattern = Regex("""^\s*DIGITALS\s+ALERT:?\s*""", RegexOption.IGNORE_CASE)
        val faultPattern = Regex(
            """^\s*(?:[^:]+\s*:\s*)?FAULT\s*-\s*(OPEN|SHORT|ISOLATE)\b""",
            RegexOption.IGNORE_CASE
        )
        return body.lines().any { line ->
            faultPattern.containsMatchIn(line.trim().replaceFirst(headerPattern, ""))
        }
    }

    private fun isHooterOpen(body: String): Boolean {
        val pattern = Regex(
            """\b(?:OPEN\s+HOOTER|HOOTER\s*:?\s*(?:->\s*)?OPEN)\b""",
            RegexOption.IGNORE_CASE
        )
        return pattern.containsMatchIn(body)
    }

    private fun isStatusReport(lower: String): Boolean {
        if (lower.contains("reset")) return false

        if (hooterStatusPattern.containsMatchIn(lower)) return true

        if (Regex("""\b(?:disarmed|armed)\b""").containsMatchIn(lower) &&
            lower.contains("alarm").not() &&
            lower.contains("panic").not() &&
            lower.contains("fire").not() &&
            lower.contains("burglar").not() &&
            lower.contains("intrusion").not()
        ) {
            return true
        }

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
                lower.contains("system status:") ||
                lower.contains("system mode:") ||
                lower.contains("system status") ||
                lower.contains("wired status") ||
                lower.contains("rf status") ||
                lower.contains("wired zone") ||
                lower.contains("rf zone")

        return hasStatusKeywords
    }

    private val hooterStatusPattern = Regex(
        """\b(?:OPEN)?HOOTER\s*:?\s*(?:->\s*)?(OPEN|CLOSE|CLOSED|NORMAL|ON|OFF)\b""",
        RegexOption.IGNORE_CASE
    )
}
