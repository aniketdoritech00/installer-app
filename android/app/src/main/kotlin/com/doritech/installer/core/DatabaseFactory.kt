package com.doritech.installer.core

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log
import java.io.File

/**
 * Thread-safe SQLite Database Factory ensuring WAL mode and busy timeout settings.
 */
object DatabaseFactory {
    private const val TAG = "DatabaseFactory"

    fun getDatabase(context: Context, readOnly: Boolean = false): SQLiteDatabase? {
        val dbPath = context.getDatabasePath(NativeConstants.DB_NAME).path
        return try {
            val dbFile = File(dbPath)
            if (dbFile.parentFile?.exists() == false && readOnly.not()) {
                dbFile.parentFile?.mkdirs()
            }

            val flags = if (readOnly) SQLiteDatabase.OPEN_READONLY else SQLiteDatabase.OPEN_READWRITE
            val db = SQLiteDatabase.openDatabase(dbPath, null, flags)
            try {
                db.enableWriteAheadLogging()
                db.rawQuery("PRAGMA busy_timeout = 5000", null)?.use { cursor ->
                    cursor.moveToFirst()
                }
            } catch (_: Exception) {
                Log.w(TAG, "Failed to configure WAL/PRAGMA busy_timeout")
            }
            db
        } catch (error: Exception) {
            Log.e(TAG, "Failed to open SQLite database at $dbPath", error)
            null
        }
    }
}
