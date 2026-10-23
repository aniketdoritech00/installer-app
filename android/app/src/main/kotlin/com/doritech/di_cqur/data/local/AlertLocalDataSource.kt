package com.doritech.di_cqur.data.local

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log
import com.doritech.di_cqur.core.DatabaseFactory
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Local Data Source managing SQLite persistence for alerts, resets, and command logs.
 */
object AlertLocalDataSource {

    private const val TAG = "AlertLocalDataSource"

    fun persistAlert(context: Context, sender: String, body: String): Boolean {
        if (sender.isBlank() || body.isBlank()) return false

        val db = DatabaseFactory.getDatabase(context, readOnly = false) ?: return false

        return try {
            var success = false
            db.use { database ->
                database.beginTransaction()
                try {
                    ensureTablesExist(database)

                    val now = Date()
                    val isoTimestamp = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US).format(now)
                    val readableTimestamp = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(now)

                    val parsed = parseAlertBody(body, isoTimestamp)
                    val digits = sender.replace(Regex("[^0-9]"), "")
                    val last10 = if (digits.length >= 10) digits.takeLast(10) else digits

                    val siteCursor = database.rawQuery(
                        "SELECT id FROM site_master WHERE (sim_number = ? OR sim_number LIKE ?) AND (is_enable = 1 OR is_enable IS NULL) LIMIT 1",
                        arrayOf(sender, "%$last10")
                    )
                    val isPanelRegistered = siteCursor.use { it.moveToFirst() }
                    if (isPanelRegistered) {
                        val cursor = database.rawQuery(
                            "SELECT id FROM alerts WHERE phoneNumber LIKE ? AND (operator = ? OR message = ?) AND isAcknowledged = 1 LIMIT 1",
                            arrayOf("%$last10", parsed.operator, parsed.message)
                        )
                        val alreadyExists = cursor.use { it.moveToFirst() }
                        if (!alreadyExists) {
                            val alertValues = ContentValues().apply {
                                put("phoneNumber", sender)
                                put("alertType", parsed.alertType)
                                put("dateTime", parsed.dateTime)
                                put("operator", parsed.operator)
                                put("eventType", parsed.eventType)
                                put("message", parsed.message)
                                put("isAcknowledged", 1)
                                put("is_request_reset", "")
                            }
                            database.insert("alerts", null, alertValues)

                            val commandValues = ContentValues().apply {
                                put("user_id", 1)
                                put("phone_no", sender)
                                put("command", body)
                                put("sent_at", readableTimestamp)
                                put("status", "Received")
                            }
                            database.insert("command_logs", null, commandValues)

                            updateDeviceStatusAlarm(database, sender, parsed.operator, parsed.message, readableTimestamp)

                            database.setTransactionSuccessful()
                            success = true
                            Log.i(TAG, "Persisted alert in SQLite for $sender (${parsed.operator})")
                        } else {
                            success = true
                        }
                    } else {
                        Log.w(TAG, "Cannot persist alert: Panel not added or enabled for $sender")
                    }
                } finally {
                    database.endTransaction()
                }
            }
            success
        } catch (_: Exception) {
            Log.e(TAG, "Failed to persist alert in SQLite")
            false
        }
    }

    fun persistReset(context: Context, sender: String, body: String): Boolean {
        if (sender.isBlank() || body.isBlank()) return false

        val db = DatabaseFactory.getDatabase(context, readOnly = false) ?: return false

        return try {
            var success = false
            db.use { database ->
                database.beginTransaction()
                try {
                    ensureTablesExist(database)

                    val readableTimestamp = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(Date())
                    val digits = sender.replace(Regex("[^0-9]"), "")
                    val last10 = if (digits.length >= 10) digits.takeLast(10) else digits

                    val updateValues = ContentValues().apply {
                        put("isAcknowledged", 0)
                        put("is_request_reset", "")
                    }
                    database.update(
                        "alerts",
                        updateValues,
                        "(phoneNumber LIKE ? OR phoneNumber = ?) AND isAcknowledged != 0",
                        arrayOf("%$last10", sender)
                    )

                    val statusValues = ContentValues().apply {
                        put("system_status", "Normal")
                        put("fire_system", "Normal")
                        put("wired_status", "Normal")
                        put("rf_status", "Normal")
                        put("wired_zone", "NNNN")
                        put("rf_zone", "NNNNNNNN")
                        put("wired_alarm", "")
                        put("rf_alarm", "")
                        put("ext_alarm", "")
                        put("received_at", readableTimestamp)
                    }
                    database.update(
                        "device_status",
                        statusValues,
                        "phone_no LIKE ?",
                        arrayOf("%$last10")
                    )

                    val commandValues = ContentValues().apply {
                        put("user_id", 1)
                        put("phone_no", sender)
                        put("command", body)
                        put("sent_at", readableTimestamp)
                        put("status", "Received")
                    }
                    database.insert("command_logs", null, commandValues)

                    database.setTransactionSuccessful()
                    success = true
                    Log.i(TAG, "Persisted reset in SQLite for $sender")
                } finally {
                    database.endTransaction()
                }
            }
            success
        } catch (_: Exception) {
            Log.e(TAG, "Failed to persist reset in SQLite")
            false
        }
    }

    fun persistCommandLog(context: Context, sender: String, body: String): Boolean {
        if (sender.isBlank() || body.isBlank()) return false

        val db = DatabaseFactory.getDatabase(context, readOnly = false) ?: return false

        return try {
            db.use { database ->
                ensureTablesExist(database)

                val readableTimestamp = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(Date())
                val commandValues = ContentValues().apply {
                    put("user_id", 1)
                    put("phone_no", sender)
                    put("command", body)
                    put("sent_at", readableTimestamp)
                    put("status", "Received")
                }
                database.insert("command_logs", null, commandValues)
                Log.i(TAG, "Persisted command_log row for $sender")
                true
            }
        } catch (_: Exception) {
            Log.e(TAG, "Failed to persist command log in SQLite")
            false
        }
    }

    private fun ensureTablesExist(db: SQLiteDatabase) {
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS alerts (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              phoneNumber TEXT,
              alertType TEXT,
              dateTime TEXT,
              operator TEXT,
              eventType TEXT,
              message TEXT,
              is_request_reset TEXT,
              isAcknowledged INTEGER DEFAULT 0
            )
        """.trimIndent())

        db.execSQL("""
            CREATE TABLE IF NOT EXISTS command_logs (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id INTEGER,
              phone_no TEXT,
              command TEXT,
              sent_at TEXT,
              status TEXT
            )
        """.trimIndent())

        db.execSQL("""
            CREATE TABLE IF NOT EXISTS device_status (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id INTEGER,
              phone_no TEXT,
              mains_power TEXT,
              solar_power TEXT,
              battery TEXT,
              signal TEXT,
              system_status TEXT,
              silence_status TEXT,
              hooter_status TEXT,
              fire_system TEXT,
              wired_zone TEXT,
              rf_zone TEXT,
              wired_status TEXT,
              rf_status TEXT,
              wired_alarm TEXT,
              rf_alarm TEXT,
              ext_alarm TEXT,
              received_at TEXT
            )
        """.trimIndent())
    }

    private data class ParsedAlert(
        val alertType: String,
        val dateTime: String,
        val operator: String,
        val eventType: String,
        val message: String
    )

    private fun parseAlertBody(body: String, defaultIsoTimestamp: String): ParsedAlert {
        val lines = body.lines().map { it.trim() }.filter { it.isNotEmpty() }
        var dateTime = defaultIsoTimestamp
        var operator = "Zone"
        var eventType = "ALARM"
        var message = body

        for (line in lines) {
            val cleanedLine = line.replace(Regex("DIGITALS\\s+ALERT:?", RegexOption.IGNORE_CASE), "").trim()
            if (cleanedLine.isEmpty()) continue

            if (cleanedLine.contains(":") || cleanedLine.contains("->")) {
                message = cleanedLine
                if (cleanedLine.contains("->")) {
                    val arrowIndex = cleanedLine.indexOf("->")
                    val before = cleanedLine.substring(0, arrowIndex).trim()
                    val after = cleanedLine.substring(arrowIndex + 2).trim()
                    if (before.contains(":")) {
                        val colonIndex = before.indexOf(":")
                        operator = before.substring(0, colonIndex).trim()
                        eventType = before.substring(colonIndex + 1).trim()
                    } else {
                        operator = before
                        eventType = "ALARM"
                    }
                    message = after
                } else if (cleanedLine.contains(":")) {
                    val colonIndex = cleanedLine.indexOf(":")
                    operator = cleanedLine.substring(0, colonIndex).trim()
                    val rest = cleanedLine.substring(colonIndex + 1).trim()
                    eventType = "ALARM"
                    message = rest
                }
            }
        }

        return ParsedAlert("DIGITALS ALERT", dateTime, operator, eventType, message)
    }

    private fun updateDeviceStatusAlarm(
        db: SQLiteDatabase,
        phone: String,
        operator: String,
        message: String,
        timestamp: String
    ) {
        val digits = phone.replace(Regex("[^0-9]"), "")
        val last10 = if (digits.length >= 10) digits.takeLast(10) else digits
        val isRf = operator.uppercase().contains("RF")
        val alarmToken = if (operator.isNotBlank()) "$operator: $message" else message

        val values = ContentValues().apply {
            put("system_status", "PANIC")
            if (isRf) {
                put("rf_alarm", alarmToken)
            } else {
                put("wired_alarm", alarmToken)
            }
            put("received_at", timestamp)
        }

        val rows = db.update(
            "device_status",
            values,
            "phone_no LIKE ?",
            arrayOf("%$last10")
        )

        if (rows == 0) {
            values.put("user_id", 1)
            values.put("phone_no", phone)
            values.put("mains_power", "YES")
            values.put("solar_power", "NO")
            values.put("battery", "OK")
            values.put("signal", "Strong")
            values.put("silence_status", "No")
            values.put("hooter_status", "Open")
            values.put("fire_system", "Alarm")
            values.put("wired_zone", "FFFF")
            values.put("rf_zone", "NNNNNNNN")
            values.put("wired_status", "PANIC")
            values.put("rf_status", "PANIC")
            values.put("wired_alarm", if (isRf) "" else alarmToken)
            values.put("rf_alarm", if (isRf) alarmToken else "")
            values.put("ext_alarm", "")
            db.insert("device_status", null, values)
        }
    }
}
