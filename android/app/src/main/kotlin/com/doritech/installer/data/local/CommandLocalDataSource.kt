package com.doritech.installer.data.local

import android.content.ContentValues
import android.content.Context
import android.util.Log
import com.doritech.installer.core.DatabaseFactory
import com.doritech.installer.domain.parser.AlarmMessageFormat
import com.doritech.installer.sms.PendingCommandNative

/**
 * Local Data Source for managing pending_commands table persistence in SQLite.
 */
object CommandLocalDataSource {

    private const val TAG = "CommandLocalDataSource"

    fun resolvePanelId(context: Context, senderPhone: String): Long? {
        val last10 = SiteLocalDataSource.normalizePhone(senderPhone)
        if (last10.isEmpty()) return null

        val db = DatabaseFactory.getDatabase(context, readOnly = true) ?: return null
        return try {
            var foundId: Long? = null
            db.use { database ->
                database.query(
                    "site_master",
                    arrayOf("id", "sim_number"),
                    null, null, null, null, null
                ).use { cursor ->
                    while (cursor.moveToNext()) {
                        val id = cursor.getLong(0)
                        val sim = cursor.getString(1) ?: ""

                        if (SiteLocalDataSource.normalizePhone(sim) == last10) {
                            foundId = id
                            break
                        }
                    }
                }
            }
            foundId
        } catch (_: Exception) {
            Log.e(TAG, "Failed to resolve panel ID for $senderPhone")
            null
        }
    }

    fun matchAndResolvePendingCommand(context: Context, panelId: Long, rawSms: String): Long? {
        val db = DatabaseFactory.getDatabase(context, readOnly = false) ?: return null
        return try {
            var resolvedCommandId: Long? = null
            db.use { database ->
                var commandIdToResolve: Long? = null
                var commandKeyStr = ""
                var commandText = ""

                database.query(
                    "pending_commands",
                    arrayOf("id", "command_key", "command"),
                    "panel_id = ? AND status = 'waiting'",
                    arrayOf(panelId.toString()),
                    null, null, null, "1"
                ).use { cursor ->
                    if (cursor.moveToFirst()) {
                        commandIdToResolve = cursor.getLong(0)
                        commandKeyStr = cursor.getString(1) ?: ""
                        commandText = cursor.getString(2) ?: ""
                    }
                }

                val id = commandIdToResolve
                if (id != null && matchesResponse(commandKeyStr, rawSms, commandText)) {
                    val now = System.currentTimeMillis()
                    val cv = ContentValues().apply {
                        put("status", "success")
                        put("resolved_at", now)
                    }
                    val updatedRows = database.update(
                        "pending_commands",
                        cv,
                        "id = ? AND status = 'waiting'",
                        arrayOf(id.toString())
                    )

                    if (updatedRows > 0) {
                        armDisarmState(commandKeyStr, rawSms)?.let { isArmed ->
                            updatePanelArmStatus(database, panelId, isArmed)
                        }
                        Log.i(TAG, "Resolved command id=$id key=$commandKeyStr natively to success")
                        resolvedCommandId = id
                    }
                }
            }
            resolvedCommandId
        } catch (error: Exception) {
            Log.e(TAG, "Failed in matchAndResolvePendingCommand", error)
            null
        }
    }

    internal fun matchesResponse(
        commandKey: String,
        rawSms: String,
        command: String = ""
    ): Boolean {
        val cleanUpper = rawSms.uppercase()
        val key = commandKey.lowercase().trim()

        return when (key) {
            "arm", "sendarmcommand" -> {
                if (Regex("""\bDISARMED\b""").containsMatchIn(cleanUpper)) {
                    false
                } else {
                    Regex("""\bARMED\b""").containsMatchIn(cleanUpper) ||
                        Regex("""\bMODE\s*1\b""").containsMatchIn(cleanUpper) ||
                        Regex("""\bARM\s+(?:OK|SUCCESS|ACCEPTED|DONE)\b""")
                            .containsMatchIn(cleanUpper) ||
                        isGenericPositiveAcknowledgement(cleanUpper)
                }
            }

            "disarm", "senddisarmcommand" -> {
                if (Regex("""\bARMED\b""").containsMatchIn(cleanUpper) &&
                    !Regex("""\bDISARMED\b""").containsMatchIn(cleanUpper)
                ) {
                    false
                } else {
                    Regex("""\bDISARMED\b""").containsMatchIn(cleanUpper) ||
                        Regex("""\bMODE\s*0\b""").containsMatchIn(cleanUpper) ||
                        Regex("""\bDISARM\s+(?:OK|SUCCESS|ACCEPTED|DONE)\b""")
                            .containsMatchIn(cleanUpper) ||
                        isGenericPositiveAcknowledgement(cleanUpper)
                }
            }

            "reset" -> cleanUpper.contains("RESET") || cleanUpper.contains("OK") || cleanUpper.contains(
                "NORMAL"
            )

            "panic" -> cleanUpper.contains("PANIC") ||
                cleanUpper.contains("EMERGENCY") ||
                Regex("""^\s*(?:OK|SUCCESS|ACCEPTED|DONE)\s*[.!]?\s*$""")
                    .matches(cleanUpper) ||
                Regex("""\bFIRE\s+(?:OK|SUCCESS|ACCEPTED|DONE)\b""")
                    .containsMatchIn(cleanUpper) ||
                AlarmMessageFormat.isFormattedAlarm(rawSms)

            "synctime", "sync_time" -> cleanUpper.contains("TIME") || cleanUpper.contains("OK") || cleanUpper.contains(
                "SET"
            )

            "changepasscode", "change_passcode" -> cleanUpper.contains("PASSCODE") || cleanUpper.contains(
                "PIN"
            ) || cleanUpper.contains("OK") || cleanUpper.contains("SET")

            "healthcheck", "health_check" -> isCompleteHealthStatusResponse(rawSms)

            "testusp", "test_usp" -> {
                if (!PanelUserLocalDataSource.hasDigitalsAlertHeader(rawSms)) {
                    false
                } else if (command.trim().uppercase().startsWith("USP ")) {
                    cleanUpper.contains("USP CHANGED") ||
                        cleanUpper.contains("USP UPDATED") ||
                        cleanUpper.contains("USP SET") ||
                        PanelUserLocalDataSource.hasValidResponse(rawSms)
                } else {
                    PanelUserLocalDataSource.hasValidResponse(rawSms)
                }
            }

            else -> cleanUpper.contains("OK") || cleanUpper.contains("SUCCESS") || cleanUpper.contains(
                "SET"
            ) || cleanUpper.contains("DIGITALS ALERT")
        }
    }

    private fun isCompleteHealthStatusResponse(rawSms: String): Boolean {
        val lines = rawSms.lineSequence().map { it.trim() }.filter { it.isNotEmpty() }.toList()
        val hasHeader = lines.any {
            it.equals("DIGITALS ALERT", ignoreCase = true) ||
                it.equals("DIGITALS ALERT:", ignoreCase = true)
        }
        if (!hasHeader) return false

        fun hasLabels(labels: List<String>): Boolean = labels.all { label ->
            lines.any { line ->
                line.contains(':') &&
                    line.substringBefore(':').trim().equals(label, ignoreCase = true)
            }
        }

        val commonLabels = listOf("Mains Power", "Solar Power", "Battery", "Signal", "System")
        val legacyAlarmLabels = listOf("Wired Alarm", "RF Alarm", "Ext Alarm")
        val zoneStatusLabels = listOf("Silence", "Hooter", "Wired zone", "RF zone")

        return hasLabels(commonLabels) &&
            (hasLabels(legacyAlarmLabels) || hasLabels(zoneStatusLabels))
    }

    private fun isGenericPositiveAcknowledgement(body: String): Boolean {
        return Regex("""\b(?:OK|SUCCESS|ACCEPTED|DONE)\b""").containsMatchIn(body) &&
            !Regex("""\b(?:NOT\s+OK|FAIL(?:ED)?|ERROR|DENIED|REJECTED)\b""")
                .containsMatchIn(body) &&
            !Regex("""\b(?:ARM|DISARM)\b""").containsMatchIn(body)
    }

    private fun armDisarmState(commandKey: String, response: String): Boolean? {
        val key = commandKey.lowercase().trim()
        val body = response.uppercase()
        val responseIsDisarmed = Regex("""\bDISARMED\b""").containsMatchIn(body) ||
            Regex("""\bMODE\s*0\b""").containsMatchIn(body)
        val responseIsArmed = Regex("""\bARMED\b""").containsMatchIn(body) ||
            Regex("""\bMODE\s*1\b""").containsMatchIn(body)

        return when (key) {
            "arm", "sendarmcommand" -> {
                when {
                    responseIsDisarmed -> null
                    responseIsArmed -> true
                    Regex("""\bARM\s+(?:OK|SUCCESS|ACCEPTED|DONE)\b""")
                        .containsMatchIn(body) -> true
                    isGenericPositiveAcknowledgement(body) -> true
                    else -> null
                }
            }
            "disarm", "senddisarmcommand" -> {
                when {
                    responseIsArmed && !responseIsDisarmed -> null
                    responseIsDisarmed -> false
                    Regex("""\bDISARM\s+(?:OK|SUCCESS|ACCEPTED|DONE)\b""")
                        .containsMatchIn(body) -> false
                    isGenericPositiveAcknowledgement(body) -> false
                    else -> null
                }
            }
            else -> null
        }
    }

    private fun updatePanelArmStatus(
        database: android.database.sqlite.SQLiteDatabase,
        panelId: Long,
        isArmed: Boolean
    ) {
        val panelPhone = database.query(
            "site_master",
            arrayOf("sim_number"),
            "id = ?",
            arrayOf(panelId.toString()),
            null,
            null,
            null,
            "1"
        ).use { cursor ->
            if (cursor.moveToFirst()) cursor.getString(0) else null
        } ?: return

        val normalizedPhone = SiteLocalDataSource.normalizePhone(panelPhone)
        if (normalizedPhone.isEmpty()) return

        val latestStatusId = database.query(
            "device_status",
            arrayOf("id", "phone_no"),
            null,
            null,
            null,
            null,
            "id DESC"
        ).use { cursor ->
            var matchedId: Long? = null
            while (cursor.moveToNext()) {
                val storedPhone = cursor.getString(1)
                if (SiteLocalDataSource.normalizePhone(storedPhone) == normalizedPhone) {
                    matchedId = cursor.getLong(0)
                    break
                }
            }
            matchedId
        }

        val receivedAt = java.text.SimpleDateFormat(
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            java.util.Locale.US
        ).format(java.util.Date())
        val values = ContentValues().apply {
            put("system_status", if (isArmed) "Armed" else "Disarmed")
            put("received_at", receivedAt)
        }

        if (latestStatusId != null) {
            val updatedRows = database.update(
                "device_status",
                values,
                "id = ?",
                arrayOf(latestStatusId.toString())
            )
            if (updatedRows == 0) {
                Log.e(TAG, "Failed to update arm status for panel $panelId")
            }
        } else {
            values.put("phone_no", panelPhone)
            if (database.insert("device_status", null, values) == -1L) {
                Log.e(TAG, "Failed to insert arm status for panel $panelId")
            }
        }
    }

    fun getActiveWaitingCommand(context: Context, panelId: Long): PendingCommandNative? {
        val db = DatabaseFactory.getDatabase(context, readOnly = true) ?: return null
        return try {
            var foundCmd: PendingCommandNative? = null
            db.use { database ->
                database.query(
                    "pending_commands",
                    arrayOf(
                        "id", "panel_id", "command", "command_key", "status",
                        "attempt", "max_attempts", "priority", "last_sent_at",
                        "deadline_at", "created_at", "resolved_at"
                    ),
                    "panel_id = ? AND status = 'waiting'",
                    arrayOf(panelId.toString()),
                    null, null, null, "1"
                ).use { cursor ->
                    if (cursor.moveToFirst()) {
                        foundCmd = cursorToCommand(cursor)
                    }
                }
            }
            foundCmd
        } catch (_: Exception) {
            Log.e(TAG, "Failed getActiveWaitingCommand")
            null
        }
    }

    fun getNextQueuedCommand(context: Context, panelId: Long): PendingCommandNative? {
        val db = DatabaseFactory.getDatabase(context, readOnly = true) ?: return null
        return try {
            var foundCmd: PendingCommandNative? = null
            db.use { database ->
                database.query(
                    "pending_commands",
                    arrayOf(
                        "id", "panel_id", "command", "command_key", "status",
                        "attempt", "max_attempts", "priority", "last_sent_at",
                        "deadline_at", "created_at", "resolved_at"
                    ),
                    "panel_id = ? AND status = 'queued'",
                    arrayOf(panelId.toString()),
                    null, null, "priority DESC, created_at ASC", "1"
                ).use { cursor ->
                    if (cursor.moveToFirst()) {
                        foundCmd = cursorToCommand(cursor)
                    }
                }
            }
            foundCmd
        } catch (_: Exception) {
            Log.e(TAG, "Failed getNextQueuedCommand")
            null
        }
    }

    fun getAllActiveCommands(context: Context): List<PendingCommandNative> {
        val db = DatabaseFactory.getDatabase(context, readOnly = true) ?: return emptyList()
        val list = mutableListOf<PendingCommandNative>()
        try {
            db.use { database ->
                database.query(
                    "pending_commands",
                    arrayOf(
                        "id", "panel_id", "command", "command_key", "status",
                        "attempt", "max_attempts", "priority", "last_sent_at",
                        "deadline_at", "created_at", "resolved_at"
                    ),
                    "status IN ('queued', 'waiting')",
                    null, null, null, "priority DESC, created_at ASC"
                ).use { cursor ->
                    while (cursor.moveToNext()) {
                        list.add(cursorToCommand(cursor))
                    }
                }
            }
        } catch (_: Exception) {
            Log.e(TAG, "Failed getAllActiveCommands")
        }
        return list
    }

    fun updateCommandStatus(
        context: Context,
        id: Long,
        status: String,
        attempt: Int? = null,
        lastSentAt: Long? = null,
        deadlineAt: Long? = null,
        resolvedAt: Long? = null
    ): Boolean {
        val db = DatabaseFactory.getDatabase(context, readOnly = false) ?: return false
        return try {
            var success = false
            db.use { database ->
                val cv = ContentValues().apply {
                    put("status", status)
                    if (attempt != null) put("attempt", attempt)
                    if (lastSentAt != null) put("last_sent_at", lastSentAt)
                    if (deadlineAt != null) put("deadline_at", deadlineAt)
                    if (resolvedAt != null) put("resolved_at", resolvedAt)
                }
                val count =
                    database.update("pending_commands", cv, "id = ?", arrayOf(id.toString()))
                success = count > 0
            }
            success
        } catch (_: Exception) {
            Log.e(TAG, "Failed updateCommandStatus")
            false
        }
    }

    private fun cursorToCommand(cursor: android.database.Cursor): PendingCommandNative {
        return PendingCommandNative(
            id = cursor.getLong(0),
            panelId = cursor.getLong(1),
            command = cursor.getString(2),
            commandKey = cursor.getString(3),
            status = cursor.getString(4),
            attempt = cursor.getInt(5),
            maxAttempts = cursor.getInt(6),
            priority = cursor.getInt(7),
            lastSentAt = if (cursor.isNull(8)) null else cursor.getLong(8),
            deadlineAt = if (cursor.isNull(9)) null else cursor.getLong(9),
            createdAt = cursor.getLong(10),
            resolvedAt = if (cursor.isNull(11)) null else cursor.getLong(11)
        )
    }
}
