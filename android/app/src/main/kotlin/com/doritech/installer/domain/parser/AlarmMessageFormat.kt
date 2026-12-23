package com.doritech.installer.domain.parser

object AlarmMessageFormat {

    private val dateTimePattern =
        Regex("""\d{1,2}[./-]\d{1,2}[./-]\d{2,4}\s+\d{1,2}:\d{2}(?::\d{2})?""")
    private val alarmEventPattern = Regex(
        """^.+:\s*ALARM\s*->\s*.+$""",
        RegexOption.IGNORE_CASE
    )
    private val fireSystemAlarmPattern = Regex(
        """^.+:\s*ALARM\s*-\s*FIRE\s*->.*$""",
        RegexOption.IGNORE_CASE
    )
    private val systemAlarmPattern = Regex(
        """^SYSTEM\b.*\bALARM\b.*$""",
        RegexOption.IGNORE_CASE
    )

    fun isFormattedAlarm(body: String): Boolean {
        val lines = body.lines().map(String::trim).filter(String::isNotEmpty)
        if (lines.firstOrNull()?.matches(Regex("""DIGITALS\s+ALERT:?""", RegexOption.IGNORE_CASE)) != true) {
            return false
        }

        val hasFireSystemAlarm = lines.any(fireSystemAlarmPattern::matches)
        val hasSystemAlarm = lines.any(systemAlarmPattern::matches)
        val hasTimestampedAlarm = lines.drop(1).any(dateTimePattern::containsMatchIn) &&
            lines.any(alarmEventPattern::matches)
        return hasFireSystemAlarm || hasSystemAlarm || hasTimestampedAlarm
    }
}
