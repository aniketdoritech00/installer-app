package com.doritech.di_cqur.data.local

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
}
