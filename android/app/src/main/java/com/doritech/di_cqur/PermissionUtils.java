package com.doritech.di_cqur;

import android.app.AppOpsManager;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Process;
import android.util.Log;

public class PermissionUtils {
    private static final String TAG = "PermissionUtils";
    
    // Hidden AppOps string Android uses internally to gate "Restricted settings"
    private static final String OPSTR_ACCESS_RESTRICTED_SETTINGS = "android:access_restricted_settings";

    /**
     * Checks if "Restricted settings" are allowed for the current app.
     * Android 13+ (API 33) restricts certain permissions (like SMS/Accessibility) 
     * for side-loaded apps until the user explicitly allows them in the App Info menu.
     */
    public static boolean isRestrictedSettingsAllowed(Context context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return true;
        }

        try {
            AppOpsManager appOps = (AppOpsManager) context.getSystemService(Context.APP_OPS_SERVICE);
            if (appOps == null) {
                return true;
            }

            // We check the hidden "android:access_restricted_settings" op.
            int mode = appOps.unsafeCheckOpNoThrow(OPSTR_ACCESS_RESTRICTED_SETTINGS, Process.myUid(), context.getPackageName());
            
            Log.d(TAG, "Restricted settings check - Mode: " + mode + " for " + context.getPackageName());

            // MODE_ALLOWED (0) - Explicitly allowed by user
            // MODE_IGNORED (1) - Blocked/Restricted
            // MODE_ERRORED (2) - Blocked/Restricted (Standard for Android 13+)
            // MODE_DEFAULT (3) - Usually means not restricted or restriction lifted
            
            // We only consider it restricted if it's explicitly ERRORED or IGNORED.
            boolean isRestricted = (mode == AppOpsManager.MODE_ERRORED || mode == 1);
            
            return !isRestricted;
        } catch (Exception e) {
            // Fallback for OEM skins or SDK 35+ where the check might fail.
            // We assume it's restricted ONLY if it's a real side-load (not Play Store/ADB).
            return !isProbablySideloaded(context);
        }
    }

    public static boolean isProbablySideloaded(Context context) {
        String installer = getInstallerPackageName(context);
        // If it's from Play Store or ADB, it's not a "restricted" side-load.
        return installer != null && 
               !installer.equals("com.android.vending") && 
               !installer.equals("com.android.shell");
    }

    public static String getInstallerPackageName(Context context) {
        String installer = null;
        try {
            PackageManager packageManager = context.getPackageManager();
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                android.content.pm.InstallSourceInfo info = packageManager.getInstallSourceInfo(context.getPackageName());
                if (info != null) {
                    installer = info.getInstallingPackageName();
                }
            } else {
                installer = packageManager.getInstallerPackageName(context.getPackageName());
            }
        } catch (Exception e) {
            Log.e(TAG, "Error getting installer: " + e.getMessage());
        }
        return installer;
    }

    public static boolean isInstalledFromPlayStore(Context context) {
        String installer = getInstallerPackageName(context);
        return "com.android.vending".equals(installer);
    }
}
