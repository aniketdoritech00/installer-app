package com.doritech.di_cqur;

import android.content.Context;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.util.Log;

public class SiteLookupHelper {

    private static final String TAG = "SiteLookupHelper";

    private static final String DB_NAME = "di_cqur_database.db";
    private static final String TABLE = "site_master";

    private static final String COL_SITE_NAME = "site_name";
    private static final String COL_SIM = "sim_number";
    private static final String COL_IS_ENABLE = "is_enable";

    public static String resolveSiteName(Context context, String sender) {
        if (sender == null || sender.isEmpty()) return null;

        SQLiteDatabase db = null;
        Cursor cursor = null;

        try {
            String dbPath = context.getDatabasePath(DB_NAME).getPath();
            db = SQLiteDatabase.openDatabase(dbPath, null, SQLiteDatabase.OPEN_READONLY);

            // Exact match + enabled only
            cursor = db.query(
                    TABLE,
                    new String[]{COL_SITE_NAME},
                    COL_SIM + " = ? AND " + COL_IS_ENABLE + " = ?",
                    new String[]{sender, "1"},
                    null,
                    null,
                    null
            );

            if (cursor.moveToFirst()) {
                return cursor.getString(0);
            }

            cursor.close();

            // Last 10 digits match + enabled only
            String digitsOnly = sender.replaceAll("[^0-9]", "");
            if (digitsOnly.length() >= 10) {
                String last10 = digitsOnly.substring(digitsOnly.length() - 10);

                cursor = db.query(
                        TABLE,
                        new String[]{COL_SITE_NAME},
                        COL_SIM + " LIKE ? AND " + COL_IS_ENABLE + " = ?",
                        new String[]{"%" + last10, "1"},
                        null,
                        null,
                        null
                );

                if (cursor.moveToFirst()) {
                    return cursor.getString(0);
                }
            }

        } catch (Exception e) {
            Log.e(TAG, "Site lookup failed for sender=" + sender, e);
        } finally {
            if (cursor != null) cursor.close();
            if (db != null) db.close();
        }

        return null;
    }
}


//package com.doritech.di_cqur;
//
//import android.content.Context;
//import android.database.Cursor;
//import android.database.sqlite.SQLiteDatabase;
//import android.util.Log;
//
//public class SiteLookupHelper {
//
//    private static final String TAG = "SiteLookupHelper";
//
//    private static final String DB_NAME       = "di_cqur_database.db";
//    private static final String TABLE         = "site_master";
//    private static final String COL_SITE_NAME = "site_name";
//    private static final String COL_SIM       = "sim_number"; // matched against SMS sender
//    private static final String COL_IS_ENABLE = "is_enable";
//    /** Returns the friendly site name for a sender, or null if no row matches. */
//    public static String resolveSiteName(Context context, String sender) {
//        if (sender == null || sender.isEmpty()) return null;
//
//        SQLiteDatabase db = null;
//        Cursor cursor = null;
//        try {
//            String dbPath = context.getDatabasePath(DB_NAME).getPath();
//            db = SQLiteDatabase.openDatabase(dbPath, null, SQLiteDatabase.OPEN_READONLY);
//            // 1) exact match first
//            cursor = db.query(TABLE, new String[]{COL_SITE_NAME},
//                    COL_SIM + " = ?", new String[]{sender}, null, null, null);
//            if (cursor.moveToFirst()) return cursor.getString(0);
//            cursor.close();
//
//            // 2) fallback: match on last 10 digits, in case stored sim_number
//            //    doesn't include the country code (+91 etc.) or vice versa
//            String digitsOnly = sender.replaceAll("[^0-9]", "");
//            if (digitsOnly.length() >= 10) {
//                String last10 = digitsOnly.substring(digitsOnly.length() - 10);
//                cursor = db.query(TABLE, new String[]{COL_SITE_NAME},
//                        COL_SIM + " LIKE ?", new String[]{"%" + last10},
//                        null, null, null);
//                if (cursor.moveToFirst()) return cursor.getString(0);
//            }
//        } catch (Exception e) {
//            Log.e(TAG, "Site lookup failed for sender=" + sender, e);
//        } finally {
//            if (cursor != null) cursor.close();
//            if (db != null) db.close();
//        }
//        return null;
//    }
//}
//
