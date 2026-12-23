package com.doritech.installer.data.local

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class CommandLocalDataSourceTest {

    @Test
    fun fireAlarmResponseResolvesPanicKeyCommand() {
        val response = """
            DIGITALS ALERT:
            ZONE 1:Alarm - Fire -> SYSTEM ALARM
        """.trimIndent()

        assertTrue(CommandLocalDataSource.matchesResponse("panic", response))
    }

    @Test
    fun healthReportDoesNotResolvePanicKeyCommand() {
        val response = """
            DIGITALS ALERT:
            Mains Power: Yes
            Battery: OK
            Fire System: Normal
        """.trimIndent()

        assertFalse(CommandLocalDataSource.matchesResponse("panic", response))
    }

    @Test
    fun plainTestUspEchoDoesNotResolveTestUspCommand() {
        assertFalse(
            CommandLocalDataSource.matchesResponse(
                commandKey = "test_usp",
                rawSms = "TEST USP 00",
                command = "TEST USP 00",
            )
        )
    }

    @Test
    fun panelUserPayloadWithoutDigitalsAlertHeaderDoesNotResolveTestUspCommand() {
        val response =
            "00,Admin,7337550140,1,1%User,8127253679,1,1%User,8005207955,1,1%User,,3,1%User,,3,1%"

        assertFalse(
            CommandLocalDataSource.matchesResponse(
                commandKey = "test_usp",
                rawSms = response,
                command = "TEST USP 00",
            )
        )
    }

    @Test
    fun healthReportWithDigitalsAlertDoesNotResolveTestUspCommand() {
        val response = """
            DIGITALS ALERT:
            Mains Power: Yes
            Battery: OK
            Signal: Strong
        """.trimIndent()

        assertFalse(
            CommandLocalDataSource.matchesResponse(
                commandKey = "test_usp",
                rawSms = response,
                command = "TEST USP 00",
            )
        )
    }

    @Test
    fun formattedPanelUserResponseWithDigitalsAlertResolvesTestUspCommand() {
        val response = """
            DIGITALS ALERT:
            00,Admin,7337550140,1,1%User,8127253679,1,1%User,8005207955,1,1%User,,3,1%User,,3,1%
        """.trimIndent()

        assertTrue(
            CommandLocalDataSource.matchesResponse(
                commandKey = "test_usp",
                rawSms = response,
                command = "TEST USP 00",
            )
        )
    }

    @Test
    fun uspChangedWithoutDigitalsAlertDoesNotResolveAdminUspWriteCommand() {
        assertFalse(
            CommandLocalDataSource.matchesResponse(
                commandKey = "test_usp",
                rawSms = "USP CHANGED",
                command = "USP 09,Admin,9876543210,1,1",
            )
        )
    }

    @Test
    fun uspChangedWithDigitalsAlertResolvesAdminUspWriteCommand() {
        val response = """
            DIGITALS ALERT:
            USP CHANGED
        """.trimIndent()

        assertTrue(
            CommandLocalDataSource.matchesResponse(
                commandKey = "test_usp",
                rawSms = response,
                command = "USP 09,Admin,9876543210,1,1",
            )
        )
    }
}
