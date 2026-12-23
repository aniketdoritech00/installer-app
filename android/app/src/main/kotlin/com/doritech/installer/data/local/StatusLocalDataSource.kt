package com.doritech.installer.data.local

import android.content.ContentValues
import android.content.Context
import android.util.Log
import com.doritech.installer.core.DatabaseFactory
import com.doritech.installer.domain.parser.ParsedStatusReport
import java.util.Date
import java.text.SimpleDateFormat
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
                    ensureHooterStatusReportedAtColumn(database)
                    val receivedAt = SimpleDateFormat(
                        "yyyy-MM-dd'T'HH:mm:ss.SSS",
                        Locale.US
                    ).format(Date())
                    val last10 = SiteLocalDataSource.normalizePhone(sender)
                    if (last10.isEmpty()) {
                        Log.w(TAG, "Cannot persist panel response with invalid sender=$sender")
                        return false
                    }

                    val statusValues = ContentValues().apply {
                        if (parsed.mainsPower.isNotBlank()) put("mains_power", parsed.mainsPower)
                        if (parsed.solarPower.isNotBlank()) put("solar_power", parsed.solarPower)
                        if (parsed.battery.isNotBlank()) put("battery", parsed.battery)
                        if (parsed.signal.isNotBlank()) put("signal", parsed.signal)
                        if (parsed.systemStatus.isNotBlank()) put("system_status", parsed.systemStatus)
                        if (parsed.silenceStatus.isNotBlank()) put("silence_status", parsed.silenceStatus)
                        if (parsed.hooterStatus.isNotBlank()) {
                            put("hooter_status", parsed.hooterStatus)
                            put("hooter_status_reported_at", receivedAt)
                        }
                        if (parsed.fireSystem.isNotBlank()) put("fire_system", parsed.fireSystem)
                        if (parsed.wiredZone.isNotBlank()) put("wired_zone", parsed.wiredZone)
                        if (parsed.rfZone.isNotBlank()) put("rf_zone", parsed.rfZone)
                        if (parsed.wiredStatus.isNotBlank()) put("wired_status", parsed.wiredStatus)
                        if (parsed.rfStatus.isNotBlank()) put("rf_status", parsed.rfStatus)
                        if (parsed.wiredAlarm.isNotBlank()) put("wired_alarm", parsed.wiredAlarm)
                        if (parsed.rfAlarm.isNotBlank()) put("rf_alarm", parsed.rfAlarm)
                        if (parsed.extAlarm.isNotBlank()) put("ext_alarm", parsed.extAlarm)
                        put("received_at", receivedAt)
                    }

                    var latestStatusId: Long? = null
                    database.query(
                        "device_status",
                        arrayOf("id", "phone_no"),
                        null,
                        null,
                        null,
                        null,
                        "id DESC"
                    ).use { cursor ->
                        while (cursor.moveToNext()) {
                            val storedPhone = cursor.getString(1)
                            if (SiteLocalDataSource.normalizePhone(storedPhone) == last10) {
                                latestStatusId = cursor.getLong(0)
                                break
                            }
                        }
                    }

                    if (latestStatusId != null) {
                        database.update(
                            "device_status",
                            statusValues,
                            "id = ?",
                            arrayOf(latestStatusId.toString())
                        )
                    } else {
                        statusValues.put("user_id", 1)
                        statusValues.put("phone_no", sender)
                        database.insert("device_status", null, statusValues)
                    }

                    database.setTransactionSuccessful()
                    success = true
                    Log.i(TAG, "Persisted panel response for $sender (System: ${parsed.systemStatus})")
                } finally {
                    database.endTransaction()
                }
            }
            success
        } catch (error: Exception) {
            Log.e(TAG, "Failed to persist status report in SQLite for $sender", error)
            false
        }
    }

    @JvmStatic
    fun ensureHooterStatusReportedAtColumn(database: android.database.sqlite.SQLiteDatabase) {
        val hasColumn = database.rawQuery("PRAGMA table_info(device_status)", null).use { cursor ->
            val nameColumn = cursor.getColumnIndexOrThrow("name")
            var found = false
            while (cursor.moveToNext()) {
                if (cursor.getString(nameColumn) == "hooter_status_reported_at") {
                    found = true
                    break
                }
            }
            found
        }
        if (!hasColumn) {
            database.execSQL(
                "ALTER TABLE device_status ADD COLUMN hooter_status_reported_at TEXT"
            )
        }
    }
}
