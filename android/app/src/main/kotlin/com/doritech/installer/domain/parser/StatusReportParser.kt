package com.doritech.installer.domain.parser

/**
 * Parsed data holder for Panel Status Reports.
 */
data class ParsedStatusReport(
    val mainsPower: String = "",
    val solarPower: String = "",
    val battery: String = "",
    val signal: String = "",
    val systemStatus: String = "",
    val silenceStatus: String = "",
    val hooterStatus: String = "",
    val fireSystem: String = "",
    val wiredZone: String = "",
    val rfZone: String = "",
    val wiredStatus: String = "",
    val rfStatus: String = "",
    val wiredAlarm: String = "",
    val rfAlarm: String = "",
    val extAlarm: String = ""
)

/**
 * Pure Domain parser for status report SMS messages.
 */
object StatusReportParser {

    fun parse(body: String): ParsedStatusReport {
        val values = mutableMapOf<String, String>()
        val content = body
            .replace(
                Regex("""^\s*DIGITALS\s+ALERT\s*:?\s*""", RegexOption.IGNORE_CASE),
                ""
            )
            .replace('\r', '\n')

        fieldPattern.findAll(content).forEach { match ->
            val key = match.groupValues[1].lowercase().replace(Regex("""\s+"""), " ")
            val value = match.groupValues[2].trim()
            if (value.isNotEmpty()) {
                values[key] = value
            }
        }

        val systemStatus = values["system"]
            ?: values["system status"]
            ?: values["system mode"]
            ?: standaloneSystemStatus.find(content.trim())?.groupValues?.get(1)
            ?: ""
        val hooterStatus = hooterStatusPattern.find(content)
            ?.groupValues
            ?.get(1)
            ?: values["hooter"].orEmpty()

        return ParsedStatusReport(
            mainsPower = values["mains power"].orEmpty(),
            solarPower = values["solar power"].orEmpty(),
            battery = values["battery"].orEmpty(),
            signal = values["signal"].orEmpty(),
            systemStatus = systemStatus,
            silenceStatus = values["silence"].orEmpty(),
            hooterStatus = hooterStatus,
            fireSystem = values["fire system"].orEmpty(),
            wiredZone = values["wired zone"].orEmpty(),
            rfZone = values["rf zone"].orEmpty(),
            wiredStatus = values["wired status"].orEmpty(),
            rfStatus = values["rf status"].orEmpty(),
            wiredAlarm = values["wired alarm"].orEmpty(),
            rfAlarm = values["rf alarm"].orEmpty(),
            extAlarm = values["ext alarm"].orEmpty()
        )
    }

    private val fieldPattern = Regex(
        """(?:^|[\r\n,;|])\s*(Mains\s+Power|Solar\s+Power|Battery|Signal|System(?:\s+(?:Status|Mode))?|Silence|Hooter|Fire\s+System|Wired\s+Zone|RF\s+Zone|Wired\s+Status|RF\s+Status|Wired\s+Alarm|RF\s+Alarm|Ext\s+Alarm)\s*:\s*([^,\r\n;|]*)""",
        RegexOption.IGNORE_CASE
    )

    private val standaloneSystemStatus = Regex(
        """^(?:SYSTEM(?:\s+(?:STATUS|MODE))?\s*[:\-]?\s*)?(DISARMED|ARMED|PANIC|NORMAL)$""",
        RegexOption.IGNORE_CASE
    )

    private val hooterStatusPattern = Regex(
        """\b(?:OPEN)?HOOTER\s*:?\s*(?:->\s*)?(OPEN|CLOSE|CLOSED|NORMAL|ON|OFF)\b""",
        RegexOption.IGNORE_CASE
    )
}
