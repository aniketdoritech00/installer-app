package com.doritech.installer.data.local

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log
import com.doritech.installer.core.DatabaseFactory
import com.doritech.installer.domain.parser.AlarmMessageFormat
import com.doritech.installer.domain.parser.ExternalZoneAlarm
import com.doritech.installer.domain.parser.ExternalZoneAlarmFormat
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
        if (!AlarmMessageFormat.isFormattedAlarm(body)) {
            Log.i(TAG, "Ignoring non-alarm panel message for $sender")
            return false
        }

        val db = DatabaseFactory.getDatabase(context, readOnly = false) ?: return false

        return try {
            var success = false
            db.use { database ->
                database.beginTransaction()
                try {
                    ensureTablesExist(database)

                    val now = Date()
                    val isoTimestamp =
                        SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US).format(now)
                    val readableTimestamp =
                        SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(now)

                    val parsed = parseAlertBody(body, isoTimestamp)
                    val isPanelRegistered =
                        SiteLocalDataSource.resolveSiteName(database, sender) != null
                    if (isPanelRegistered) {
                        ExternalZoneAlarmFormat.parse(body)?.let { externalZone ->
                            val siteId = findEnabledSiteId(database, sender)
                            if (siteId != null) {
                                persistExternalZoneAlarm(
                                    database,
                                    siteId,
                                    externalZone,
                                    "${parsed.eventType} -> ${parsed.message}",
                                    readableTimestamp
                                )
                            } else {
                                Log.w(
                                    TAG,
                                    "Cannot map external alarm to an enabled site for $sender"
                                )
                            }
                        }

                        val digits = sender.replace(Regex("[^0-9]"), "")
                        val last10 = if (digits.length >= 10) digits.takeLast(10) else digits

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

                            updateDeviceStatusAlarm(
                                database,
                                sender,
                                parsed.operator,
                                parsed.message,
                                readableTimestamp
                            )

                            Log.i(TAG, "Persisted alert in SQLite for $sender (${parsed.operator})")
                        } else {
                            Log.i(
                                TAG,
                                "Alert already persisted; synchronized external zone for $sender"
                            )
                        }
                        database.setTransactionSuccessful()
                        success = true
                    } else {
                        Log.w(TAG, "Cannot persist alert: Panel not added or enabled for $sender")
                    }
                } finally {
                    database.endTransaction()
                }
            }
            success
        } catch (error: Exception) {
            Log.e(TAG, "Failed to persist alert in SQLite for $sender", error)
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

                    val readableTimestamp =
                        SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(Date())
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
                        put("hooter_status", "Normal")
                        put("hooter_status_reported_at", readableTimestamp)
                    }
                    database.update(
                        "device_status",
                        statusValues,
                        "phone_no LIKE ?",
                        arrayOf("%$last10")
                    )

                    findEnabledSiteId(database, sender)?.let { siteId ->
                        val externalZoneStatus = ContentValues().apply {
                            put("zone_message", "")
                            put("updated_at", readableTimestamp)
                        }
                        val clearedExternalZones = database.update(
                            "external_zone_master",
                            externalZoneStatus,
                            "site_id = ?",
                            arrayOf(siteId.toString())
                        )
                        Log.i(
                            TAG,
                            "Reset $clearedExternalZones external zones to NORMAL for site $siteId"
                        )
                    }

                    database.setTransactionSuccessful()
                    success = true
                    Log.i(TAG, "Persisted reset in SQLite for $sender")
                } finally {
                    database.endTransaction()
                }
            }
            success
        } catch (error: Exception) {
            Log.e(TAG, "Failed to persist reset in SQLite for $sender", error)
            false
        }
    }

    fun persistCommandLog(context: Context, sender: String, body: String): Boolean {
        if (sender.isBlank() || body.isBlank()) return false

        val db = DatabaseFactory.getDatabase(context, readOnly = false) ?: return false

        return try {
            db.use { database ->
                ensureTablesExist(database)

                val readableTimestamp =
                    SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(Date())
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
        } catch (error: Exception) {
            Log.e(TAG, "Failed to persist command log in SQLite for $sender", error)
            false
        }
    }

    private fun ensureTablesExist(db: SQLiteDatabase) {
        db.execSQL(
            """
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
        """.trimIndent()
        )

        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS command_logs (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id INTEGER,
              phone_no TEXT,
              command TEXT,
              sent_at TEXT,
              status TEXT
            )
        """.trimIndent()
        )

        db.execSQL(
            """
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
              hooter_status_reported_at TEXT,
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
        """.trimIndent()
        )

        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS external_zone_master (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              site_id INTEGER NOT NULL,
              external_zone_index INTEGER NOT NULL,
              zone_index INTEGER,
              zone_label TEXT NOT NULL,
              zone_message TEXT NOT NULL DEFAULT '',
              updated_at TEXT NOT NULL,
              FOREIGN KEY (site_id) REFERENCES site_master(id) ON DELETE CASCADE,
              UNIQUE(site_id, external_zone_index, zone_index)
            )
        """.trimIndent()
        )

        StatusLocalDataSource.ensureHooterStatusReportedAtColumn(db)
    }

    private fun findEnabledSiteId(db: SQLiteDatabase, sender: String): Long? {
        val normalizedSender = SiteLocalDataSource.normalizePhone(sender)
        db.query(
            "site_master",
            arrayOf("id", "sim_number", "is_enable"),
            null,
            null,
            null,
            null,
            null
        ).use { cursor ->
            while (cursor.moveToNext()) {
                val simNumber = cursor.getString(1) ?: continue
                val isEnabled = !cursor.isNull(2) && cursor.getInt(2) == 1
                if (
                    isEnabled &&
                    SiteLocalDataSource.normalizePhone(simNumber) == normalizedSender
                ) {
                    return cursor.getLong(0)
                }
            }
        }
        return null
    }

    private fun persistExternalZoneAlarm(
        db: SQLiteDatabase,
        siteId: Long,
        zone: ExternalZoneAlarm,
        message: String,
        timestamp: String
    ) {
        val selection = if (zone.zoneIndex == null) {
            "site_id = ? AND external_zone_index = ? AND zone_index IS NULL"
        } else {
            "site_id = ? AND external_zone_index = ? AND zone_index = ?"
        }
        val selectionArgs = mutableListOf(siteId.toString(), zone.externalZoneIndex.toString())
        zone.zoneIndex?.let { selectionArgs.add(it.toString()) }
        val values = ContentValues().apply {
            put("site_id", siteId)
            put("external_zone_index", zone.externalZoneIndex)
            if (zone.zoneIndex == null) putNull("zone_index") else put("zone_index", zone.zoneIndex)
            put("zone_label", zone.zoneLabel)
            put("zone_message", message)
            put("updated_at", timestamp)
        }

        val updatedRows =
            db.update("external_zone_master", values, selection, selectionArgs.toTypedArray())
        if (updatedRows == 0) {
            db.insertOrThrow("external_zone_master", null, values)
        }
        Log.i(
            TAG,
            "Persisted external zone ${zone.externalZoneIndex}/${zone.zoneIndex} for site $siteId"
        )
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

        val eventLine = lines.firstOrNull {
            it.contains("ALARM", ignoreCase = true)
        }?.replace(
            Regex("DIGITALS\\s+ALERT:?", RegexOption.IGNORE_CASE),
            ""
        )?.trim()

        if (eventLine != null) {
            val externalTelemetry = Regex(
                """EXT\.?\s*ZONE\s*:?\s*(\d+)\s*/\s*(\d+)""",
                RegexOption.IGNORE_CASE
            ).find(eventLine)
            if (externalTelemetry != null) {
                operator = "Zone ${externalTelemetry.groupValues[1].toInt()}"
                eventType = "ALARM"
                message = "External Zone ${externalTelemetry.groupValues[2].toInt()} alarm"
            } else if (eventLine.contains("->")) {
                val arrowIndex = eventLine.indexOf("->")
                val beforeArrow = eventLine.substring(0, arrowIndex).trim()
                val afterArrow = eventLine.substring(arrowIndex + 2).trim()
                val labelPart = beforeArrow.substringBefore(":").trim()
                val eventTypePart = beforeArrow.substringAfter(":", "").trim()
                val externalPair = Regex(
                    """^EXT\s+(\d+)\s*/\s*(\d+)$""",
                    RegexOption.IGNORE_CASE
                ).matchEntire(labelPart)
                val externalZone = Regex(
                    """^EXTZONE\s*(\d+)$""",
                    RegexOption.IGNORE_CASE
                ).matchEntire(labelPart)

                when {
                    externalPair != null -> {
                        operator = "Zone ${externalPair.groupValues[1].toInt()}"
                        eventType = eventTypePart.ifBlank { "ALARM" }
                        message =
                            "External Zone ${externalPair.groupValues[2].toInt()}: $afterArrow"
                    }

                    externalZone != null -> {
                        operator = "Zone${externalZone.groupValues[1]}"
                        eventType = eventTypePart.ifBlank { "ALARM" }
                        message = afterArrow
                    }

                    beforeArrow.contains(":") -> {
                        operator = labelPart
                        eventType = eventTypePart
                        message = afterArrow
                    }

                    else -> {
                        operator = beforeArrow
                        eventType = "ALARM"
                        message = afterArrow
                    }
                }
            } else if (eventLine.contains(":")) {
                operator = eventLine.substringBefore(":").trim()
                message = eventLine.substringAfter(":").trim()
            } else {
                operator = "SYSTEM"
                message = eventLine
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

        var latestStatusId: Long? = null
        db.query(
            "device_status",
            arrayOf("id", "phone_no"),
            null,
            null,
            null,
            null,
            "id DESC"
        ).use { cursor ->
            while (cursor.moveToNext()) {
                val storedPhone = cursor.getString(1) ?: continue
                val storedDigits = storedPhone.replace(Regex("[^0-9]"), "")
                val storedLast10 =
                    if (storedDigits.length >= 10) storedDigits.takeLast(10) else storedDigits
                if (storedLast10 == last10) {
                    latestStatusId = cursor.getLong(0)
                    break
                }
            }
        }

        if (latestStatusId != null) {
            db.update(
                "device_status",
                values,
                "id = ?",
                arrayOf(latestStatusId.toString())
            )
        } else {
            values.put("user_id", 1)
            values.put("phone_no", phone)
            db.insert("device_status", null, values)
        }
    }
}
