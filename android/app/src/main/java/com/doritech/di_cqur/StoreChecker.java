package com.doritech.di_cqur;

import android.app.AppOpsManager;
import android.content.Context;
import android.content.pm.InstallSourceInfo;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Process;
import android.util.Log;

/**
 * Utility class to detect the installation source and restricted settings state.
 * Helps in determining if the app is sideloaded and if Android 13+ restricted settings are active.
 */
public class StoreChecker {

    private static final String TAG = "STORE_CHECKER";
    private static final String PLAY_STORE_PACKAGE = "com.android.vending";
    
    // OPSTR_ACCESS_RESTRICTED_SETTINGS is hidden in public API but available as a string
    private static final String OPSTR_ACCESS_RESTRICTED_SETTINGS = "android:access_restricted_settings";

    public static String getInstallerSource(Context context) {
        String installer = null;
        try {
            PackageManager pm = context.getPackageManager();
            String packageName = context.getPackageName();

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                InstallSourceInfo info = pm.getInstallSourceInfo(packageName);
                if (info != null) {
                    installer = info.getInstallingPackageName();
                }
            } else {
                installer = pm.getInstallerPackageName(packageName);
            }
        } catch (Exception e) {
            Log.e(TAG, "Failed to get installer package name", e);
        }
        
        Log.d(TAG, "Detected Installer Source: " + (installer == null ? "Sideloaded/Unknown" : installer));
        return installer;
    }

    public static boolean isInstalledFromPlayStore(Context context) {
        String source = getInstallerSource(context);
        return PLAY_STORE_PACKAGE.equals(source);
    }

    public static boolean isSideloaded(Context context) {
        return !isInstalledFromPlayStore(context);
    }

    /**
     * Detects if the app was installed via ADB (Android Studio / Command Line).
     */
    public static boolean isAdbInstall(Context context) {
        String source = getInstallerSource(context);
        // ADB installs often have 'com.android.shell' or null as the installer.
        return source == null || source.equals("com.android.shell");
    }

    /**
     * Checks if the app is allowed to access sensitive permissions on Android 13+.
     * Returns false if settings are "Restricted" (typical for sideloaded apps).
     */
    public static boolean isRestrictedSettingsAllowed(Context context) {
        if (Build.VERSION.SDK_INT < 33) {
            return true;
        }

        // ADB/Debug installs are never restricted by Android's security policy.
        if (isAdbInstall(context)) {
            Log.d(TAG, "ADB Install detected: Restricted settings NOT applicable.");
            return true;
        }

        try {
            AppOpsManager appOps = (AppOpsManager) context.getSystemService(Context.APP_OPS_SERVICE);
            if (appOps == null) return true;

            int mode = appOps.unsafeCheckOpNoThrow(OPSTR_ACCESS_RESTRICTED_SETTINGS, 
                                                   Process.myUid(), 
                                                   context.getPackageName());
            
            Log.d(TAG, "Restricted settings mode: " + mode);
            
            // mode 0 (MODE_ALLOWED) means restrictions are LIFTED or not present.
            return mode == AppOpsManager.MODE_ALLOWED;
            
        } catch (SecurityException e) {
            Log.w(TAG, "SecurityException: App is likely Restricted");
            return false;
        } catch (Exception e) {
            Log.e(TAG, "Error checking restricted settings", e);
            return true;
        }
    }
}
