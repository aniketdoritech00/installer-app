package com.doritech.installer.domain.parser

data class ExternalZoneAlarm(
    val externalZoneIndex: Int,
    val zoneIndex: Int?,
    val zoneLabel: String
)

object ExternalZoneAlarmFormat {
    fun parse(body: String): ExternalZoneAlarm? {
        val eventLine = body.lines()
            .map(String::trim)
            .firstOrNull { it.contains("ALARM", ignoreCase = true) }
            ?: return null

        Regex(
            """^EXT\s+(\d+)\s*/\s*(\d+)\s*:""",
            RegexOption.IGNORE_CASE
        ).find(eventLine)?.let { match ->
            val zoneIndex = match.groupValues[1].toIntOrNull() ?: return null
            val externalZoneIndex = match.groupValues[2].toIntOrNull() ?: return null
            return ExternalZoneAlarm(
                externalZoneIndex = externalZoneIndex,
                zoneIndex = zoneIndex,
                zoneLabel = "Zone $zoneIndex"
            )
        }

        Regex(
            """^EXTZONE\s*(\d+)\s*:""",
            RegexOption.IGNORE_CASE
        ).find(eventLine)?.let { match ->
            val externalZoneIndex = match.groupValues[1].toIntOrNull() ?: return null
            return ExternalZoneAlarm(
                externalZoneIndex = externalZoneIndex,
                zoneIndex = null,
                zoneLabel = "Zone${match.groupValues[1]}"
            )
        }

        Regex(
            """\bEXT\.?\s*ZONE\s*:?\s*(\d+)\s*/\s*(\d+)""",
            RegexOption.IGNORE_CASE
        ).find(eventLine)?.let { match ->
            val zoneIndex = match.groupValues[1].toIntOrNull() ?: return null
            val externalZoneIndex = match.groupValues[2].toIntOrNull() ?: return null
            return ExternalZoneAlarm(
                externalZoneIndex = externalZoneIndex,
                zoneIndex = zoneIndex,
                zoneLabel = "Zone $zoneIndex"
            )
        }

        return null
    }
}
