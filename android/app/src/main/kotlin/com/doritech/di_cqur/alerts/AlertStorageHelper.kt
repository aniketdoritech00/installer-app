package com.doritech.di_cqur.alerts

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log
import java.io.File
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Autonomously persists incoming DIGITALS ALERT messages directly into SQLite (`app_database.db`)
 * when the app process is killed or running in background.
 * Matches exact Flutter sqflite schema (`alerts`, `command_logs`, `device_status`, `site_master`).
 */
object AlertStorageHelper {

    private const val TAG = "AlertStorageHelper"
    private const val DB_NAME = "app_database.db"

    @JvmStatic
    fun persistAlert(context: Context, sender: String, body: String): Boolean {
        if (sender.isBlank() || body.isBlank()) return false

        return try {
            val dbPath = context.getDatabasePath(DB_NAME).path
            val dbFile = File(dbPath)
            if (dbFile.parentFile?.exists() == false) {
                dbFile.parentFile?.mkdirs()
            }

            val db = SQLiteDatabase.openOrCreateDatabase(dbPath, null)

            db.use { database ->
                database.beginTransaction()
                try {
                    // Ensure tables exist before inserting
                    ensureTablesExist(database)

                    val now = Date()
                    val isoTimestamp = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US).format(now)
                    val readableTimestamp = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(now)

                    // 1. Parse Alert Details
                    val parsed = parseAlertBody(body, isoTimestamp)

                    // 2. Insert into `alerts` table
                    val alertValues = ContentValues().apply {
                        put("phoneNumber", sender)
                        put("alertType", parsed.alertType)
                        put("dateTime", parsed.dateTime)
                        put("operator", parsed.operator)
                        put("eventType", parsed.eventType)
                        put("message", parsed.message)
                        put("isAcknowledged", 1) // 1 indicates active alert
                        put("is_request_reset", "")
                    }
                    val alertId = database.insert("alerts", null, alertValues)
                    Log.d(TAG, "Persisted `alerts` row id=$alertId for sender=$sender")

                    // 3. Insert into `command_logs` table
                    val commandValues = ContentValues().apply {
                        put("user_id", 1)
                        put("phone_no", sender)
                        put("command", body)
                        put("sent_at", readableTimestamp)
                        put("status", "Received")
                    }
                    database.insert("command_logs", null, commandValues)

                    // 4. Update or Insert `device_status` table
                    updateDeviceStatusAlarm(database, sender, parsed.operator, parsed.message, readableTimestamp)

                    database.setTransactionSuccessful()
                    Log.i(TAG, "Successfully persisted killed-state alert in SQLite: ${parsed.eventType} (${parsed.operator})")
                    true
                } finally {
                    database.endTransaction()
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to persist alert in SQLite: ${e.message}", e)
            false
        }
    }

    @JvmStatic
    fun persistReset(context: Context, sender: String, body: String): Boolean {
        if (sender.isBlank() || body.isBlank()) return false

        return try {
            val dbPath = context.getDatabasePath(DB_NAME).path
            val dbFile = File(dbPath)
            if (!dbFile.exists()) return false

            val db = SQLiteDatabase.openDatabase(
                dbPath,
                null,
                SQLiteDatabase.OPEN_READWRITE
            )

            db.use { database ->
                database.beginTransaction()
                try {
                    ensureTablesExist(database)

                    val now = Date()
                    val readableTimestamp = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(now)
                    val digits = sender.replace(Regex("[^0-9]"), "")
                    val last10 = if (digits.length >= 10) digits.takeLast(10) else digits

                    // 1. Mark matching active alerts in `alerts` table as reset (isAcknowledged = 0)
                    val updateValues = ContentValues().apply {
                        put("isAcknowledged", 0)
                        put("is_request_reset", "")
                    }
                    val updatedRows = database.update(
                        "alerts",
                        updateValues,
                        "phoneNumber LIKE ? AND isAcknowledged = 1",
                        arrayOf("%$last10")
                    )
                    Log.d(TAG, "Updated $updatedRows active alerts as reset for sender=$sender")

                    // 2. Insert into `command_logs`
                    val commandValues = ContentValues().apply {
                        put("user_id", 1)
                        put("phone_no", sender)
                        put("command", body)
                        put("sent_at", readableTimestamp)
                        put("status", "Received")
                    }
                    database.insert("command_logs", null, commandValues)

                    database.setTransactionSuccessful()
                    Log.i(TAG, "Successfully persisted reset message in SQLite for sender=$sender")
                    true
                } finally {
                    database.endTransaction()
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to persist reset in SQLite: ${e.message}", e)
            false
        }
    }

    @JvmStatic
    fun persistCommandLog(context: Context, sender: String, body: String): Boolean {
        if (sender.isBlank() || body.isBlank()) return false

        return try {
            val dbPath = context.getDatabasePath(DB_NAME).path
            val dbFile = File(dbPath)
            if (dbFile.parentFile?.exists() == false) {
                dbFile.parentFile?.mkdirs()
            }

            val db = SQLiteDatabase.openOrCreateDatabase(dbPath, null)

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
                Log.i(TAG, "Persisted general DIGITALS ALERT `command_logs` row for $sender")
                true
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to persist command log in SQLite: ${e.message}", e)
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
            if (line.contains("DIGITALS ALERT", ignoreCase = true)) {
                continue
            }
            if (line.matches(Regex(".*\\d{2}[./-]\\d{2}[./-]\\d{2,4}.*"))) {
                try {
                    val parts = line.split(" ")
                    if (parts.size >= 2) {
                        val dateParts = parts[0].split(Regex("[./-]"))
                        val timeParts = parts[1].split(":")
                        if (dateParts.size == 3 && timeParts.size >= 2) {
                            val year = if (dateParts[2].length == 2) "20" + dateParts[2] else dateParts[2]
                            val cal = java.util.Calendar.getInstance()
                            cal.set(
                                year.toInt(),
                                dateParts[1].toInt() - 1,
                                dateParts[0].toInt(),
                                timeParts[0].toInt(),
                                timeParts[1].toInt(),
                                if (timeParts.size > 2) timeParts[2].toInt() else 0
                            )
                            dateTime = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US).format(cal.time)
                            continue
                        }
                    }
                } catch (_: Exception) {}
            }
            if (line.contains(":") || line.contains("->")) {
                message = line
                if (line.contains(":")) {
                    val parts = line.split(":", limit = 2)
                    operator = parts[0].trim()
                    val rest = parts[1].trim()
                    if (rest.contains("->")) {
                        val subParts = rest.split("->", limit = 2)
                        eventType = subParts[0].trim()
                        message = subParts[1].trim()
                    } else {
                        eventType = rest
                    }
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
