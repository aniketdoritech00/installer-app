package com.doritech.installer.data.local

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log
import com.doritech.installer.core.DatabaseFactory
import org.json.JSONException
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object PanelUserLocalDataSource {

    private const val TAG = "PanelUserLocalDataSource"
    private const val MAX_USER_CODE = 49
    private val userRoles = listOf("DISABLE", "ADMIN", "ONLY_ARM", "ONLY_DISARM", "ARM_DISARM")

    private data class ParsedUser(
        val panelCode: Int,
        val name: String,
        val phone: String,
        val roleIndex: Int,
        val receiverGroup: Int
    )

    private data class ParsedResponse(
        val startCode: Int,
        val users: List<ParsedUser>
    )

    fun hasDigitalsAlertHeader(body: String): Boolean {
        val firstNonEmptyLine = body.lineSequence()
            .map { it.trim() }
            .firstOrNull { it.isNotEmpty() }
            ?: return false
        return Regex("""^DIGITALS\s+ALERT:?(?:\s|$)""", RegexOption.IGNORE_CASE)
            .containsMatchIn(firstNonEmptyLine)
    }

    fun hasValidResponse(body: String): Boolean {
        return parseResponse(body)?.users?.isNotEmpty() == true
    }

    fun persistResponse(context: Context, sender: String, body: String): Boolean {
        val parsed = parseResponse(body)
        if (parsed == null || parsed.users.isEmpty()) {
            Log.i(TAG, "Incoming response did not contain parseable panel-user records")
            return false
        }

        val database = DatabaseFactory.getDatabase(context, readOnly = false) ?: return false
        return try {
            val panelPhone = findPanelPhone(database, sender) ?: sender
            val normalizedPhone = normalizePhone(panelPhone)
            if (normalizedPhone.isEmpty()) {
                Log.e(TAG, "Unable to normalize panel phone for sender=$sender")
                return false
            }

            val userIds = mutableMapOf<Int, Long>()
            database.beginTransaction()
            try {
                parsed.users.forEach { user ->
                    val userId = upsertUser(database, panelPhone, user)
                    userIds[user.panelCode - parsed.startCode] = userId
                }
                upsertWindow(database, panelPhone, parsed.startCode, userIds)
                database.setTransactionSuccessful()
            } finally {
                database.endTransaction()
            }

            val updatedAt = SimpleDateFormat("hh:mm a", Locale.US).format(Date())
            val groups = parsed.users
                .filter { it.panelCode in 0..MAX_USER_CODE }
                .groupBy { it.panelCode / 5 }
            val highlightSaved = saveGroupHighlights(
                context = context,
                panelPhones = listOf(panelPhone, normalizedPhone, normalizePhone(sender)).distinct(),
                groups = groups,
                updatedAt = updatedAt
            )
            if (!highlightSaved) {
                Log.e(TAG, "Panel-user data saved, but group highlight preference could not be saved")
            }

            Log.i(
                TAG,
                "Persisted ${parsed.users.size} panel users for ${normalizePhone(panelPhone)} " +
                    "from response startCode=${parsed.startCode}"
            )
            true
        } catch (error: Exception) {
            Log.e(TAG, "Failed to persist panel-user response from $sender", error)
            false
        } finally {
            database.close()
        }
    }

    private fun parseResponse(body: String): ParsedResponse? {
        if (!hasDigitalsAlertHeader(body)) return null

        var payload = body.trim()
            .replaceFirst(Regex("""^DIGITALS\s+ALERT:?\s*""", RegexOption.IGNORE_CASE), "")
            .trim()
            .replaceFirst(Regex("""^USP\s*""", RegexOption.IGNORE_CASE), "")
            .trim()
        if (payload.isEmpty()) return null

        val records = when {
            payload.contains('%') -> payload.split('%').map(String::trim).filter(String::isNotEmpty)
            payload.contains('\n') -> payload.lines().map(String::trim).filter(String::isNotEmpty)
            else -> listOf(payload)
        }

        var startCode: Int? = null
        val users = mutableListOf<ParsedUser>()
        records.forEach { record ->
            if (users.size >= 5) return@forEach
            var fields = record.split(',').map(String::trim)

            if (startCode == null &&
                fields.size >= 5 &&
                fields[0].matches(Regex("""\d{1,3}"""))
            ) {
                startCode = fields[0].toIntOrNull()
                fields = fields.drop(1)
            } else if (startCode == null &&
                fields.size == 4 &&
                fields[0].matches(Regex("""\d{1,3}""")) &&
                fields[1].isEmpty()
            ) {
                startCode = fields[0].toIntOrNull()
                fields = listOf("") + fields.drop(2)
            }

            if (fields.size < 4) return@forEach
            val code = startCode ?: 0
            val roleIndex = fields[2].toIntOrNull() ?: 0
            users.add(
                ParsedUser(
                    panelCode = code + users.size,
                    name = fields[0],
                    phone = fields[1],
                    roleIndex = roleIndex,
                    receiverGroup = fields[3].toIntOrNull() ?: 0
                )
            )
        }

        val resolvedStart = startCode ?: 0
        if (resolvedStart !in 0..MAX_USER_CODE || users.isEmpty()) return null
        return ParsedResponse(resolvedStart, users)
    }

    private fun findPanelPhone(database: SQLiteDatabase, sender: String): String? {
        val normalizedSender = normalizePhone(sender)
        database.query(
            "site_master",
            arrayOf("sim_number"),
            null,
            null,
            null,
            null,
            null
        ).use { cursor ->
            while (cursor.moveToNext()) {
                val simNumber = cursor.getString(0) ?: continue
                if (normalizePhone(simNumber) == normalizedSender) return simNumber
            }
        }
        return null
    }

    private fun upsertUser(
        database: SQLiteDatabase,
        panelPhone: String,
        user: ParsedUser
    ): Long {
        val role = userRoles.getOrNull(user.roleIndex) ?: "UNKNOWN"
        val values = ContentValues().apply {
            put("code_id", user.panelCode)
            put("panel_sim_number", panelPhone)
            put("name", user.name)
            put("phone_no", user.phone)
            put("user_type", role)
            put("userTypeIndex", user.roleIndex)
            put("receiver_group", user.receiverGroup.toString())
            put("isActive", 1)
            put("created_at", SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US).format(Date()))
        }

        val existingId = database.query(
            "panel_users",
            arrayOf("id"),
            "panel_sim_number = ? AND code_id = ?",
            arrayOf(panelPhone, user.panelCode.toString()),
            null,
            null,
            null,
            "1"
        ).use { cursor ->
            if (cursor.moveToFirst()) cursor.getLong(0) else null
        }

        if (existingId != null) {
            val updatedRows = database.update(
                "panel_users",
                values,
                "id = ?",
                arrayOf(existingId.toString())
            )
            if (updatedRows == 0) {
                throw IllegalStateException("Could not update panel user ${user.panelCode}")
            }
            return existingId
        }

        val insertedId = database.insert("panel_users", null, values)
        if (insertedId == -1L) {
            throw IllegalStateException("Could not insert panel user ${user.panelCode}")
        }
        return insertedId
    }

    private fun upsertWindow(
        database: SQLiteDatabase,
        panelPhone: String,
        startCode: Int,
        userIds: Map<Int, Long>
    ) {
        val values = ContentValues().apply {
            put("panel_sim_number", panelPhone)
            put("get_code", startCode)
            putNullableId("slot_0_user_id", userIds[0])
            putNullableId("slot_1_user_id", userIds[1])
            putNullableId("slot_2_user_id", userIds[2])
            putNullableId("slot_3_user_id", userIds[3])
            putNullableId("slot_4_user_id", userIds[4])
            put("updated_at", SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US).format(Date()))
        }
        val rowId = database.insertWithOnConflict(
            "panel_code_window_map",
            null,
            values,
            SQLiteDatabase.CONFLICT_REPLACE
        )
        if (rowId == -1L) {
            throw IllegalStateException("Could not save panel user window $startCode")
        }
    }

    private fun ContentValues.putNullableId(key: String, value: Long?) {
        if (value == null) putNull(key) else put(key, value)
    }

    private fun saveGroupHighlights(
        context: Context,
        panelPhones: List<String>,
        groups: Map<Int, List<ParsedUser>>,
        updatedAt: String
    ): Boolean {
        val preferences = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val editor = preferences.edit()
        for (phone in panelPhones.filter(String::isNotEmpty)) {
            val preferenceKey = "flutter.updated_user_groups_$phone"
            val groupData = try {
                val saved = preferences.getString(preferenceKey, null)
                if (saved.isNullOrBlank()) JSONObject() else JSONObject(saved)
            } catch (error: JSONException) {
                Log.w(TAG, "Existing group highlight data is invalid for $phone; replacing it", error)
                JSONObject()
            }

            groups.forEach { (groupIndex, users) ->
                val lastUserIndex = users.maxOf { it.panelCode }
                groupData.put(
                    groupIndex.toString(),
                    JSONObject()
                        .put("time", updatedAt)
                        .put("lastUserIndex", lastUserIndex)
                )
            }
            editor.putString(preferenceKey, groupData.toString())
        }
        return editor.commit()
    }

    private fun normalizePhone(phone: String): String {
        val digits = phone.filter(Char::isDigit)
        return if (digits.length >= 10) digits.takeLast(10) else digits
    }
}
