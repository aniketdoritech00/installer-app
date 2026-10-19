package com.doritech.di_cqur.data.local

import android.content.ContentValues
import android.content.Context
import android.util.Log
import com.doritech.di_cqur.core.DatabaseFactory
import com.doritech.di_cqur.sms.PendingCommandNative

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

                database.query(
                    "pending_commands",
                    arrayOf("id", "command_key"),
                    "panel_id = ? AND status = 'waiting'",
                    arrayOf(panelId.toString()),
                    null, null, null, "1"
                ).use { cursor ->
                    if (cursor.moveToFirst()) {
                        commandIdToResolve = cursor.getLong(0)
                        commandKeyStr = cursor.getString(1) ?: ""
                    }
                }

                val id = commandIdToResolve
                if (id != null && matchesResponse(commandKeyStr, rawSms)) {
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
                        Log.i(TAG, "Resolved command id=$id key=$commandKeyStr natively to success")
                        resolvedCommandId = id
                    }
                }
            }
            resolvedCommandId
        } catch (_: Exception) {
            Log.e(TAG, "Failed in matchAndResolvePendingCommand")
            null
        }
    }

    private fun matchesResponse(commandKey: String, rawSms: String): Boolean {
        val cleanUpper = rawSms.uppercase()
        val key = commandKey.lowercase().trim()

        return when (key) {
            "arm", "sendarmcommand" -> cleanUpper.contains("ARMED") || cleanUpper.contains("MODE 1") || cleanUpper.contains(
                "ARM OK"
            ) || cleanUpper.contains("OK")

            "disarm", "senddisarmcommand" -> cleanUpper.contains("DISARMED") || cleanUpper.contains(
                "MODE 0"
            ) || cleanUpper.contains("DISARM OK") || cleanUpper.contains("OK")

            "reset" -> cleanUpper.contains("RESET") || cleanUpper.contains("OK") || cleanUpper.contains(
                "NORMAL"
            )

            "panic" -> cleanUpper.contains("PANIC") || cleanUpper.contains("EMERGENCY") || cleanUpper.contains(
                "OK"
            )

            "synctime", "sync_time" -> cleanUpper.contains("TIME") || cleanUpper.contains("OK") || cleanUpper.contains(
                "SET"
            )

            "changepasscode", "change_passcode" -> cleanUpper.contains("PASSCODE") || cleanUpper.contains(
                "PIN"
            ) || cleanUpper.contains("OK") || cleanUpper.contains("SET")

            "healthcheck", "health_check" -> cleanUpper.contains("HEALTH") || cleanUpper.contains("STATUS") || cleanUpper.contains(
                "MAINS"
            ) || cleanUpper.contains("BATTERY") || cleanUpper.contains("OK")

            "testusp", "test_usp" -> cleanUpper.contains("USP") || cleanUpper.contains("USER") || cleanUpper.contains("%") || cleanUpper.contains("OK") || cleanUpper.contains("SUCCESS") || cleanUpper.contains("DIGITALS ALERT")

            else -> cleanUpper.contains("OK") || cleanUpper.contains("SUCCESS") || cleanUpper.contains(
                "SET"
            ) || cleanUpper.contains("DIGITALS ALERT")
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
