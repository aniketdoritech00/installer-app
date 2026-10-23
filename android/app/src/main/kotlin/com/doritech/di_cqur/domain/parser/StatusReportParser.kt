package com.doritech.di_cqur.domain.parser

/**
 * Parsed data holder for Panel Status Reports.
 */
data class ParsedStatusReport(
    val mainsPower: String = "",
    val solarPower: String = "",
    val battery: String = "",
    val signal: String = "",
    val systemStatus: String = "",
    val wiredAlarm: String = "",
    val rfAlarm: String = "",
    val extAlarm: String = ""
)

/**
 * Pure Domain parser for status report SMS messages.
 */
object StatusReportParser {

    fun parse(body: String): ParsedStatusReport {
        var mainsPower = ""
        var solarPower = ""
        var battery = ""
        var signal = ""
        var systemStatus = ""
        var wiredAlarm = ""
        var rfAlarm = ""
        var extAlarm = ""

        body.lines().forEach { line ->
            val trimmed = line.trim()
            val lower = trimmed.lowercase()
            when {
                lower.startsWith("mains power:") -> mainsPower = trimmed.substringAfter(":").trim()
                lower.startsWith("solar power:") -> solarPower = trimmed.substringAfter(":").trim()
                lower.startsWith("battery:") -> battery = trimmed.substringAfter(":").trim()
                lower.startsWith("signal:") -> signal = trimmed.substringAfter(":").trim()
                lower.startsWith("system:") -> systemStatus = trimmed.substringAfter(":").trim()
                lower.startsWith("wired alarm:") -> wiredAlarm = trimmed.substringAfter(":").trim()
                lower.startsWith("rf alarm:") -> rfAlarm = trimmed.substringAfter(":").trim()
                lower.startsWith("ext alarm:") -> extAlarm = trimmed.substringAfter(":").trim()
            }
        }

        return ParsedStatusReport(
            mainsPower = mainsPower,
            solarPower = solarPower,
            battery = battery,
            signal = signal,
            systemStatus = systemStatus,
            wiredAlarm = wiredAlarm,
            rfAlarm = rfAlarm,
            extAlarm = extAlarm
        )
    }
}
