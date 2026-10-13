package com.doritech.di_cqur.sms

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log

data class PendingCommandNative(
    val id: Long,
    val panelId: Long,
    val command: String,
    val commandKey: String,
    val status: String,
    val attempt: Int,
    val maxAttempts: Int,
    val priority: Int,
    val lastSentAt: Long?,
    val deadlineAt: Long?,
    val createdAt: Long,
    val resolvedAt: Long?
)

object PendingCommandDatabaseHelper {
    private const val TAG = "PendingCommandDbHelper"
    private const val DB_NAME = "app_database.db"

    private fun getDb(context: Context, readOnly: Boolean = false): SQLiteDatabase? {
        return try {
            val path = context.getDatabasePath(DB_NAME).path
            val flags =
                if (readOnly) SQLiteDatabase.OPEN_READONLY else SQLiteDatabase.OPEN_READWRITE
            val db = SQLiteDatabase.openDatabase(path, null, flags)
            try {
                db.enableWriteAheadLogging()
                db.rawQuery("PRAGMA busy_timeout = 5000", null)?.use { cursor ->
                    cursor.moveToFirst()
                }
            } catch (e: Exception) {
                Log.w(TAG, "Failed to set PRAGMA busy_timeout or WAL: $e")
            }
            db
        } catch (e: Exception) {
            Log.e(TAG, "Failed to open database $DB_NAME", e)
            null
        }
    }

    private fun normalizePhone(phone: String): String {
        val digits = phone.replace(Regex("[^0-9]"), "")
        return if (digits.length >= 10) digits.takeLast(10) else digits
    }

    fun resolvePanelId(context: Context, senderPhone: String): Long? {
        val last10 = normalizePhone(senderPhone)
        if (last10.isEmpty()) return null

        val db = getDb(context, readOnly = true) ?: return null
        return try {
            db.use { database ->
                database.query(
                    "site_master",
                    arrayOf("id", "sim_number"),
                    null, null, null, null, null
                ).use { cursor ->
                    while (cursor.moveToNext()) {
                        val id = cursor.getLong(0)
                        val sim = cursor.getString(1) ?: ""

                        if (normalizePhone(sim) == last10) {
                            return id
                        }
                    }
                }
                null
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to resolve panel ID for $senderPhone", e)
            null
        }
    }

    fun matchAndResolvePendingCommand(context: Context, panelId: Long, rawSms: String): Long? {
        val db = getDb(context, readOnly = false) ?: return null
        return try {
            db.use { database ->
                var commandIdToResolve: Long? = null

                database.query(
                    "pending_commands",
                    arrayOf("id"),
                    "panel_id = ? AND status = 'waiting'",
                    arrayOf(panelId.toString()),
                    null, null, null, "1"
                ).use { cursor ->
                    if (cursor.moveToFirst()) {
                        commandIdToResolve = cursor.getLong(0)
                    }
                }

                val id = commandIdToResolve ?: return null

                if (matchesResponse(rawSms)) {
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
                        Log.i(TAG, "Successfully resolved command id=$id natively to success")
                        return id
                    }
                }
                null
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed in matchAndResolvePendingCommand", e)
            null
        }
    }

    private fun matchesResponse(rawSms: String): Boolean {
        val upper = rawSms.uppercase()
        // Strict match: Only resolve command when SMS header contains "DIGITALS ALERT:"
        return upper.contains("DIGITALS ALERT:") || upper.contains("DIGITALS ALERT")
    }

    fun getActiveWaitingCommand(context: Context, panelId: Long): PendingCommandNative? {
        val db = getDb(context, readOnly = true) ?: return null
        return try {
            db.use { database ->
                database.query(
                    "pending_commands",
                    arrayOf(
                        "id",
                        "panel_id",
                        "command",
                        "command_key",
                        "status",
                        "attempt",
                        "max_attempts",
                        "priority",
                        "last_sent_at",
                        "deadline_at",
                        "created_at",
                        "resolved_at"
                    ),
                    "panel_id = ? AND status = 'waiting'",
                    arrayOf(panelId.toString()),
                    null, null, null, "1"
                ).use { cursor ->
                    if (cursor.moveToFirst()) {
                        cursorToCommand(cursor)
                    } else null
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed getActiveWaitingCommand", e)
            null
        }
    }

    fun getNextQueuedCommand(context: Context, panelId: Long): PendingCommandNative? {
        val db = getDb(context, readOnly = true) ?: return null
        return try {
            db.use { database ->
                database.query(
                    "pending_commands",
                    arrayOf(
                        "id",
                        "panel_id",
                        "command",
                        "command_key",
                        "status",
                        "attempt",
                        "max_attempts",
                        "priority",
                        "last_sent_at",
                        "deadline_at",
                        "created_at",
                        "resolved_at"
                    ),
                    "panel_id = ? AND status = 'queued'",
                    arrayOf(panelId.toString()),
                    null, null, "priority DESC, created_at ASC", "1"
                ).use { cursor ->
                    if (cursor.moveToFirst()) {
                        cursorToCommand(cursor)
                    } else null
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed getNextQueuedCommand", e)
            null
        }
    }

    fun getAllActiveCommands(context: Context): List<PendingCommandNative> {
        val db = getDb(context, readOnly = true) ?: return emptyList()
        val list = mutableListOf<PendingCommandNative>()
        try {
            db.use { database ->
                database.query(
                    "pending_commands",
                    arrayOf(
                        "id",
                        "panel_id",
                        "command",
                        "command_key",
                        "status",
                        "attempt",
                        "max_attempts",
                        "priority",
                        "last_sent_at",
                        "deadline_at",
                        "created_at",
                        "resolved_at"
                    ),
                    "status IN ('queued', 'waiting')",
                    null, null, null, "priority DESC, created_at ASC"
                ).use { cursor ->
                    while (cursor.moveToNext()) {
                        list.add(cursorToCommand(cursor))
                    }
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed getAllActiveCommands", e)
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
        val db = getDb(context, readOnly = false) ?: return false
        return try {
            db.use { database ->
                val cv = ContentValues().apply {
                    put("status", status)
                    attempt?.let { put("attempt", it) }
                    lastSentAt?.let { put("last_sent_at", it) }
                    deadlineAt?.let { put("deadline_at", it) }
                    resolvedAt?.let { put("resolved_at", it) }
                }
                val count =
                    database.update("pending_commands", cv, "id = ?", arrayOf(id.toString()))
                count > 0
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed updateCommandStatus", e)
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
