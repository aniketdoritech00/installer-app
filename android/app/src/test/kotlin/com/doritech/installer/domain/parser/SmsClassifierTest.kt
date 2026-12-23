package com.doritech.installer.domain.parser

import com.doritech.installer.domain.model.SmsCategory
import org.junit.Assert.assertEquals
import org.junit.Test

class SmsClassifierTest {
    @Test
    fun screenshotFormatAlarmWithHealthFieldsIsClassifiedAsAlarm() {
        val body = """
            DIGITALS ALERT:
            05.05.2026 16:51:34
            Zone 1:Alarm -> Sensor Alarm
            Mains Power: Yes
            Battery: OK
            Hooter: Open
        """.trimIndent()

        assertEquals(SmsCategory.ALARM_EVENT, SmsClassifier.classify(body))
    }

    @Test
    fun digitalsAlarmLineFromScreenshotFormatIsClassifiedAsAlarm() {
        val body = """
            DIGITALS ALERT:
            05.05.2026 16:51:34
            DIGITALS:Alarm -> Sensor Alarm
        """.trimIndent()

        assertEquals(SmsCategory.ALARM_EVENT, SmsClassifier.classify(body))
    }

    @Test
    fun operatorSystemSensorFaultAlarmIsClassifiedAsAlarm() {
        val body = """
            DIGITALS ALERT:
            29.10.2026 15:17:38
            Operator02 :Alarm ->System/Sensor Fault
        """.trimIndent()

        assertEquals(SmsCategory.ALARM_EVENT, SmsClassifier.classify(body))
    }

    @Test
    fun zoneFireSystemAlarmWithoutTimestampIsClassifiedAsAlarm() {
        val body = """
            DIGITALS ALERT:
            ZONE 1:Alarm - Fire -> SYSTEM ALARM
        """.trimIndent()

        assertEquals(SmsCategory.ALARM_EVENT, SmsClassifier.classify(body))
    }

    @Test
    fun fireSystemAlarmWithDynamicOperatorWithoutTimestampIsClassifiedAsAlarm() {
        val body = """
            DIGITALS ALERT:
            ANUJ:Alarm - Fire -> System Alarm
        """.trimIndent()

        assertEquals(SmsCategory.ALARM_EVENT, SmsClassifier.classify(body))
    }

    @Test
    fun systemAlarmTelegramFormatWithoutArrowIsClassifiedAsAlarm() {
        val body = """
            DIGITALS ALERT:
            SYSTEM 2603250141 22.05.26 15:04:18 Alarm,Ext.Zone:1/4
        """.trimIndent()

        assertEquals(SmsCategory.ALARM_EVENT, SmsClassifier.classify(body))
    }

    @Test
    fun healthStatusAlarmFieldsDoNotCreateAlarmEvent() {
        val body = """
            DIGITALS ALERT:
            Mains Power: Yes
            Battery: OK
            Hooter: Close
            Zone 1: Fire
            RF Alarm: Open
        """.trimIndent()

        assertEquals(SmsCategory.STATUS_REPORT, SmsClassifier.classify(body))
    }

    @Test
    fun normalHealthReportWithFireSystemIsClassifiedAsStatus() {
        val body = """
            Mains Power: Yes
            Battery: OK
            Hooter: Normal
            Fire System: Normal
            Wired Alarm: Normal
        """.trimIndent()

        assertEquals(SmsCategory.STATUS_REPORT, SmsClassifier.classify(body))
    }

    @Test
    fun zoneAlarmWithoutScreenshotFormatIsNotClassifiedAsAlarm() {
        assertEquals(
            SmsCategory.OTHER,
            SmsClassifier.classify("Zone 1 -> Fire"),
        )
    }
}
