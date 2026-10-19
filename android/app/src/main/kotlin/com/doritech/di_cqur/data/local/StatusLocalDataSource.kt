package com.doritech.di_cqur.data.local

import android.content.ContentValues
import android.content.Context
import android.util.Log
import com.doritech.di_cqur.core.DatabaseFactory
import com.doritech.di_cqur.domain.parser.ParsedStatusReport
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Local Data Source for managing device_status table persistence in SQLite.
 */
object StatusLocalDataSource {

    private const val TAG = "StatusLocalDataSource"

    fun persistStatusReport(context: Context, sender: String, body: String, parsed: ParsedStatusReport): Boolean {
        if (sender.isBlank() || body.isBlank()) return false

        val db = DatabaseFactory.getDatabase(context, readOnly = false) ?: return false

        return try {
            var success = false
            db.use { database ->
                database.beginTransaction()
                try {
                    val readableTimestamp = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(Date())
                    val digits = sender.replace(Regex("[^0-9]"), "")
                    val last10 = if (digits.length >= 10) digits.takeLast(10) else digits

                    val commandValues = ContentValues().apply {
                        put("user_id", 1)
                        put("phone_no", sender)
                        put("command", body)
                        put("sent_at", readableTimestamp)
                        put("status", "Received")
                    }
                    database.insert("command_logs", null, commandValues)

                    val statusValues = ContentValues().apply {
                        if (parsed.mainsPower.isNotBlank()) put("mains_power", parsed.mainsPower)
                        if (parsed.solarPower.isNotBlank()) put("solar_power", parsed.solarPower)
                        if (parsed.battery.isNotBlank()) put("battery", parsed.battery)
                        if (parsed.signal.isNotBlank()) put("signal", parsed.signal)
                        if (parsed.systemStatus.isNotBlank()) put("system_status", parsed.systemStatus)
                        put("wired_alarm", parsed.wiredAlarm)
                        put("rf_alarm", parsed.rfAlarm)
                        put("ext_alarm", parsed.extAlarm)
                        put("received_at", readableTimestamp)
                    }

                    val updatedRows = database.update(
                        "device_status",
                        statusValues,
                        "phone_no LIKE ? OR phone_no = ?",
                        arrayOf("%$last10", sender)
                    )

                    if (updatedRows == 0) {
                        statusValues.put("user_id", 1)
                        statusValues.put("phone_no", sender)
                        statusValues.put("silence_status", "No")
                        statusValues.put("hooter_status", "Open")
                        statusValues.put("fire_system", "Normal")
                        statusValues.put("wired_zone", "NNNN")
                        statusValues.put("rf_zone", "NNNNNNNN")
                        statusValues.put("wired_status", "Normal")
                        statusValues.put("rf_status", "Normal")
                        database.insert("device_status", null, statusValues)
                    }

                    database.setTransactionSuccessful()
                    success = true
                    Log.i(TAG, "Persisted status report in device_status for $sender (System: ${parsed.systemStatus})")
                } finally {
                    database.endTransaction()
                }
            }
            success
        } catch (_: Exception) {
            Log.e(TAG, "Failed to persist status report in SQLite")
            false
        }
    }
}
