package com.doritech.installer.utils

import android.app.AppOpsManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Process
import android.util.Log

/**
 * Utility to detect the installation source and Android 13+ restricted settings state.
 * Identifies if the app is sideloaded and whether restricted settings are active.
 */
object StoreChecker {

    private const val TAG = "STORE_CHECKER"
    private const val PLAY_STORE_PACKAGE = "com.android.vending"
    private const val OPSTR_ACCESS_RESTRICTED_SETTINGS = "android:access_restricted_settings"

    @JvmStatic
    fun getInstallerSource(context: Context): String? {
        var installer: String? = null
        try {
            val pm = context.packageManager
            val packageName = context.packageName

            installer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val info = pm.getInstallSourceInfo(packageName)
                info.installingPackageName
            } else {
                @Suppress("DEPRECATION")
                pm.getInstallerPackageName(packageName)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to get installer package name", e)
        }

        Log.d(TAG, "Detected Installer Source: ${installer ?: "Sideloaded/Unknown"}")
        return installer
    }

    @JvmStatic
    fun isInstalledFromPlayStore(context: Context): Boolean {
        val source = getInstallerSource(context)
        return PLAY_STORE_PACKAGE == source
    }

    @JvmStatic
    fun isSideloaded(context: Context): Boolean = !isInstalledFromPlayStore(context)

    @JvmStatic
    fun isAdbInstall(context: Context): Boolean {
        val source = getInstallerSource(context)
        return source == null || source == "com.android.shell"
    }

    @JvmStatic
    fun isRestrictedSettingsAllowed(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return true
        }

        if (isAdbInstall(context)) {
            Log.d(TAG, "ADB Install detected: Restricted settings NOT applicable.")
            return true
        }

        return try {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return true

            val mode = appOps.unsafeCheckOpNoThrow(
                OPSTR_ACCESS_RESTRICTED_SETTINGS,
                Process.myUid(),
                context.packageName
            )

            Log.d(TAG, "Restricted settings mode: $mode")
            mode == AppOpsManager.MODE_ALLOWED
        } catch (e: SecurityException) {
            Log.w(TAG, "SecurityException: App is likely Restricted", e)
            false
        } catch (e: Exception) {
            Log.e(TAG, "Error checking restricted settings", e)
            true
        }
    }
}
