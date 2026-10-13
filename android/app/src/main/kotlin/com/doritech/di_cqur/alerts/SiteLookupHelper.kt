package com.doritech.di_cqur.alerts

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log
import java.io.File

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

    fun normalizePhone(phone: String?): String {
        if (phone.isNullOrBlank()) return ""
        val digits = phone.replace(Regex("[^0-9]"), "")
        return if (digits.length >= 10) digits.takeLast(10) else digits
    }

    @JvmStatic
    fun resolveSiteName(context: Context, sender: String?): String? {
        if (sender.isNullOrEmpty()) return null

        val last10 = normalizePhone(sender)
        if (last10.isEmpty()) return null

        return try {
            val dbPath = context.getDatabasePath(DB_NAME).path
            val dbFile = File(dbPath)
            if (!dbFile.exists()) return null

            val db = SQLiteDatabase.openDatabase(dbPath, null, SQLiteDatabase.OPEN_READONLY)

            db.use { database ->
                database.query(
                    TABLE,
                    arrayOf(COL_SITE_NAME, COL_SIM, COL_IS_ENABLE),
                    null, null, null, null, null
                ).use { cursor ->
                    while (cursor.moveToNext()) {
                        val siteName = cursor.getString(0) ?: ""
                        val sim = cursor.getString(1) ?: ""
                        val isEnable = if (cursor.isNull(2)) 1 else cursor.getInt(2)

                        val simLast10 = normalizePhone(sim)
                        if (sim == sender || (simLast10.isNotEmpty() && simLast10 == last10)) {
                            return if (isEnable == 1) {
                                siteName.ifBlank { "Security Panel" }
                            } else {
                                Log.d(TAG, "Panel exists for sender=$sender ($siteName) but is disabled (is_enable=0)")
                                null
                            }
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

    @JvmStatic
    fun isPanelAdded(context: Context, sender: String?): Boolean {
        return resolveSiteName(context, sender) != null
    }
}

