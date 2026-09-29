package com.doritech.di_cqur.alerts

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log

/**
 * Resolves incoming phone numbers to site names using local SQLite database.
 */
object SiteLookupHelper {

    private const val TAG = "SiteLookupHelper"
    private const val DB_NAME = "app_database.db"
    private const val TABLE = "site_master"
    private const val COL_SITE_NAME = "site_name"
    private const val COL_SIM = "sim_number"
    private const val COL_IS_ENABLE = "is_enable"

    @JvmStatic
    fun resolveSiteName(context: Context, sender: String?): String? {
        if (sender.isNullOrEmpty()) return null

        return try {
            val dbPath = context.getDatabasePath(DB_NAME).path
            val db = SQLiteDatabase.openDatabase(dbPath, null, SQLiteDatabase.OPEN_READONLY)

            db.use { database ->
                database.query(
                    TABLE,
                    arrayOf(COL_SITE_NAME),
                    "$COL_SIM = ? AND $COL_IS_ENABLE = ?",
                    arrayOf(sender, "1"),
                    null, null, null
                ).use { cursor ->
                    if (cursor.moveToFirst()) {
                        return cursor.getString(0)
                    }
                }

                val digitsOnly = sender.replace(Regex("[^0-9]"), "")
                if (digitsOnly.length >= 10) {
                    val last10 = digitsOnly.takeLast(10)
                    database.query(
                        TABLE,
                        arrayOf(COL_SITE_NAME),
                        "$COL_SIM LIKE ?",
                        arrayOf("%$last10"),
                        null, null, null
                    ).use { cursor ->
                        if (cursor.moveToFirst()) {
                            return cursor.getString(0)
                        }
                    }
                }
                null
            }
        } catch (e: Exception) {
            Log.e(TAG, "Site lookup failed for sender=$sender", e)
            null
        }
    }
}
