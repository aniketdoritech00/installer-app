package com.doritech.installer.domain.parser

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ExternalZoneAlarmFormatTest {
    @Test
    fun parsesExtPairWithInnerZoneAndExternalZoneNumber() {
        val result = ExternalZoneAlarmFormat.parse(
            """
                DIGITALS ALERT:
                Ext 1/3:Alarm - Fire -> System Alarm
            """.trimIndent()
        )

        assertEquals(3, result?.externalZoneIndex)
        assertEquals(1, result?.zoneIndex)
        assertEquals("Zone 1", result?.zoneLabel)
    }

    @Test
    fun parsesExtZoneLabelWithoutInnerZoneNumber() {
        val result = ExternalZoneAlarmFormat.parse(
            """
                DIGITALS ALERT:
                ExtZone010:Alarm - Fire -> System Alarm
            """.trimIndent()
        )

        assertEquals(10, result?.externalZoneIndex)
        assertNull(result?.zoneIndex)
        assertEquals("Zone010", result?.zoneLabel)
    }

    @Test
    fun parsesSystemExternalZoneTelemetry() {
        val result = ExternalZoneAlarmFormat.parse(
            "DIGITALS ALERT:\nSYSTEM 2603250141 22.05.26 15:04:18 Alarm,Ext.Zone:1/4"
        )

        assertEquals(4, result?.externalZoneIndex)
        assertEquals(1, result?.zoneIndex)
        assertEquals("Zone 1", result?.zoneLabel)
    }
}
