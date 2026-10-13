package com.doritech.di_cqur.sms

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        Log.i(TAG, "BootReceiver triggered action=$action")

        if (action == Intent.ACTION_BOOT_COMPLETED || action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            val serviceIntent = Intent(context, CommandRetryService::class.java).apply {
                this.action = CommandRetryService.ACTION_CHECK_ALL
            }
            try {
                context.startService(serviceIntent)
            } catch (e: Exception) {
                Log.e(TAG, "Failed to start CommandRetryService on boot", e)
            }
        }
    }

    companion object {
        private const val TAG = "BootReceiver"
    }
}
