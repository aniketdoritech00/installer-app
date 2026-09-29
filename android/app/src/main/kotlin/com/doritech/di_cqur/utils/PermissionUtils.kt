package com.doritech.di_cqur.utils

import android.content.Context

/**
 * Legacy compatibility wrapper delegating to [StoreChecker].
 */
object PermissionUtils {
    @JvmStatic
    fun isRestrictedSettingsAllowed(context: Context): Boolean =
        StoreChecker.isRestrictedSettingsAllowed(context)

    @JvmStatic
    fun isProbablySideloaded(context: Context): Boolean =
        StoreChecker.isSideloaded(context)

    @JvmStatic
    fun getInstallerPackageName(context: Context): String? =
        StoreChecker.getInstallerSource(context)

    @JvmStatic
    fun isInstalledFromPlayStore(context: Context): Boolean =
        StoreChecker.isInstalledFromPlayStore(context)
}
