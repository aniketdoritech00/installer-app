package com.doritech.installer.domain.parser

import com.doritech.installer.domain.model.SmsCategory
import org.junit.Assert.assertEquals
import org.junit.Test

class StatusReportParserTest {
    @Test
    fun parsesHooterOpenArrowFormat() {
        val body = """
            DIGITALS ALERT:
            Hooter Open -> System/Sensor
            Fault
        """.trimIndent()

        assertEquals(SmsCategory.STATUS_REPORT, SmsClassifier.classify(body))
        assertEquals("Open", StatusReportParser.parse(body).hooterStatus)
    }

    @Test
    fun parsesSystemOpenHooterFormat() {
        val body = """
            DIGITALS ALERT:
            SYSTEM 2603250141 21.05.26
            17:30:11 OpenHooter : Open
        """.trimIndent()

        assertEquals(SmsCategory.STATUS_REPORT, SmsClassifier.classify(body))
        assertEquals("Open", StatusReportParser.parse(body).hooterStatus)
    }
}
