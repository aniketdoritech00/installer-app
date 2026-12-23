package com.doritech.installer.data.local

import android.content.ContentValues
import android.content.Context
import android.util.Log
import com.doritech.installer.core.DatabaseFactory

data class PendingIncomingSms(
    val id: Long,
    val sender: String,
    val body: String
)

object IncomingSmsInboxLocalDataSource {

    private const val TAG = "IncomingSmsInbox"
    private const val TABLE = "incoming_sms_inbox"

    fun enqueue(context: Context, sender: String, body: String): Long? {
        val database = DatabaseFactory.getDatabase(context, readOnly = false) ?: return null
        return try {
            createTableIfNeeded(database)
            val values = ContentValues().apply {
                put("sender", sender)
                put("body", body)
                put("received_at", System.currentTimeMillis())
            }
            database.insert(TABLE, null, values).takeIf { it != -1L }
        } catch (error: Exception) {
            Log.e(TAG, "Failed to add incoming SMS to the durable inbox", error)
            null
        } finally {
            database.close()
        }
    }

    fun getPending(context: Context): List<PendingIncomingSms> {
        val database = DatabaseFactory.getDatabase(context, readOnly = false)
            ?: throw IllegalStateException("Application database is unavailable")
        return try {
            createTableIfNeeded(database)
            database.query(
                TABLE,
                arrayOf("_id", "sender", "body"),
                null,
                null,
                null,
                null,
                "_id ASC"
            ).use { cursor ->
                buildList {
                    while (cursor.moveToNext()) {
                        add(
                            PendingIncomingSms(
                                id = cursor.getLong(0),
                                sender = cursor.getString(1),
                                body = cursor.getString(2)
                            )
                        )
                    }
                }
            }
        } catch (error: Exception) {
            Log.e(TAG, "Failed to read pending incoming SMS records", error)
            throw error
        } finally {
            database.close()
        }
    }

    fun acknowledge(context: Context, id: Long): Boolean {
        val database = DatabaseFactory.getDatabase(context, readOnly = false)
            ?: throw IllegalStateException("Application database is unavailable")
        return try {
            createTableIfNeeded(database)
            val deleted = database.delete(TABLE, "_id = ?", arrayOf(id.toString())) > 0
            deleted || database.query(
                TABLE,
                arrayOf("_id"),
                "_id = ?",
                arrayOf(id.toString()),
                null,
                null,
                null,
                "1"
            ).use { cursor -> !cursor.moveToFirst() }
        } catch (error: Exception) {
            Log.e(TAG, "Failed to acknowledge incoming SMS id=$id", error)
            throw error
        } finally {
            database.close()
        }
    }

    private fun createTableIfNeeded(database: android.database.sqlite.SQLiteDatabase) {
        database.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE (
                _id INTEGER PRIMARY KEY AUTOINCREMENT,
                sender TEXT NOT NULL,
                body TEXT NOT NULL,
                received_at INTEGER NOT NULL
            )
            """.trimIndent()
        )
    }
}
