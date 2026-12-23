package com.doritech.installer.data.local

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log
import com.doritech.installer.core.DatabaseFactory

/**
 * Local Data Source for resolving site names and phone numbers from site_master table.
 */
object SiteLocalDataSource {

    private const val TAG = "SiteLocalDataSource"

    fun normalizePhone(phone: String?): String {
        if (phone.isNullOrBlank()) return ""
        val digits = phone.replace(Regex("[^0-9]"), "")
        return if (digits.length >= 10) digits.takeLast(10) else digits
    }

    fun resolveSiteName(context: Context, sender: String?): String? {
        if (sender.isNullOrEmpty()) return null

        val db = DatabaseFactory.getDatabase(context, readOnly = true) ?: return null

        return try {
            db.use { database -> resolveSiteName(database, sender) }
        } catch (_: Exception) {
            Log.e(TAG, "Site lookup failed for sender=$sender")
            null
        }
    }

    fun resolveSiteName(database: SQLiteDatabase, sender: String?): String? {
        if (sender.isNullOrEmpty()) return null

        val normalizedSender = normalizePhone(sender)
        if (normalizedSender.isEmpty()) return null

        database.query(
            "site_master",
            arrayOf("site_name", "sim_number", "is_enable"),
            null, null, null, null, null
        ).use { cursor ->
            while (cursor.moveToNext()) {
                val siteName = cursor.getString(0) ?: ""
                val simNumber = cursor.getString(1) ?: ""
                if (normalizePhone(simNumber) != normalizedSender) continue

                val isEnabled = !cursor.isNull(2) && cursor.getInt(2) == 1
                if (isEnabled) {
                    return siteName.ifBlank { "Security Panel" }
                }

                Log.d(TAG, "Panel exists for $sender ($siteName) but is disabled")
                return null
            }
        }
        return null
    }
}
