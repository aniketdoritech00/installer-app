package com.doritech.di_cqur.data.local

import android.content.Context
import android.util.Log
import com.doritech.di_cqur.core.DatabaseFactory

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

        val last10 = normalizePhone(sender)
        if (last10.isEmpty()) return null

        val db = DatabaseFactory.getDatabase(context, readOnly = true) ?: return null

        return try {
            var foundSite: String? = null
            db.use { database ->
                database.query(
                    "site_master",
                    arrayOf("site_name", "sim_number", "is_enable"),
                    null, null, null, null, null
                ).use { cursor ->
                    while (cursor.moveToNext()) {
                        val siteName = cursor.getString(0) ?: ""
                        val sim = cursor.getString(1) ?: ""
                        val isEnable = if (cursor.isNull(2)) 1 else cursor.getInt(2)

                        val simLast10 = normalizePhone(sim)
                        if (sim == sender || (simLast10.isNotEmpty() && simLast10 == last10)) {
                            if (isEnable == 1) {
                                foundSite = siteName.ifBlank { "Security Panel" }
                            } else {
                                Log.d(TAG, "Panel exists for $sender ($siteName) but is disabled")
                            }
                            break
                        }
                    }
                }
            }
            foundSite
        } catch (_: Exception) {
            Log.e(TAG, "Site lookup failed for sender=$sender")
            null
        }
    }
}
