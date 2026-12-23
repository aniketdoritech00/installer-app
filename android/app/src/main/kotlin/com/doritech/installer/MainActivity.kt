package com.doritech.installer

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.doritech.installer.presentation.notifications.NotificationManagerHelper
import com.doritech.installer.sms.SimSmsHandler
import com.doritech.installer.sms.SmsChannelManager
import com.doritech.installer.utils.StoreChecker

class MainActivity: FlutterFragmentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannel()
        handleAlertIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleAlertIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        SmsChannelManager.setAppInForeground(true)
    }

    override fun onPause() {
        super.onPause()
        SmsChannelManager.setAppInForeground(false)
    }

    override fun onDestroy() {
        SmsChannelManager.setAppInForeground(false)
        SmsChannelManager.unregister()
        super.onDestroy()
    }

    private fun handleAlertIntent(intent: Intent?) {
        if (intent == null) return
        val isOpenAlert = intent.getBooleanExtra("open_alert", false)
        val isOpenStatus = intent.getBooleanExtra("open_status", false)
        val isOpenZoneFault = intent.getBooleanExtra("open_zone_fault", false)

        if (isOpenZoneFault) {
            val payload = mapOf(
                "sender" to (intent.getStringExtra("sender") ?: ""),
                "siteName" to (intent.getStringExtra("siteName") ?: ""),
                "body" to (intent.getStringExtra("body") ?: "")
            )
            initialZoneFaultPayload = payload
            alertMethodChannel?.invokeMethod("onZoneFaultReceived", payload)
        } else if (isOpenAlert) {
            val body = intent.getStringExtra("body") ?: "Emergency Security Alert"
            val siteName = intent.getStringExtra("siteName")
            val payload = if (!siteName.isNullOrEmpty()) "$siteName: $body" else body

            initialAlertPayload = payload

            fun sendAlert() {
                try {
                    alertMethodChannel?.invokeMethod("onAlertReceived", payload)
                } catch (e: Exception) {
                    android.util.Log.e("MainActivity", "Error invoking onAlertReceived: ${e.message}")
                }
            }

            sendAlert()
            Handler(Looper.getMainLooper()).postDelayed({ sendAlert() }, 300)
            Handler(Looper.getMainLooper()).postDelayed({ sendAlert() }, 800)
            Handler(Looper.getMainLooper()).postDelayed({ sendAlert() }, 1500)
        } else if (isOpenStatus) {
            val sender = intent.getStringExtra("sender") ?: ""
            val siteName = intent.getStringExtra("siteName") ?: ""
            val body = intent.getStringExtra("body") ?: ""
            val payloadMap = mapOf("sender" to sender, "siteName" to siteName, "body" to body)

            initialStatusPayload = payloadMap

            fun sendStatus() {
                try {
                    alertMethodChannel?.invokeMethod("onStatusReceived", payloadMap)
                } catch (e: Exception) {
                    android.util.Log.e("MainActivity", "Error invoking onStatusReceived: ${e.message}")
                }
            }

            sendStatus()
            Handler(Looper.getMainLooper()).postDelayed({ sendStatus() }, 300)
            Handler(Looper.getMainLooper()).postDelayed({ sendStatus() }, 800)
            Handler(Looper.getMainLooper()).postDelayed({ sendStatus() }, 1500)
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val name = "Security Alarms"
            val descriptionText = "High priority alarms for intrusion detection"
            val importance = NotificationManager.IMPORTANCE_HIGH
            val channel = NotificationChannel(NOTIF_CHANNEL_ID, name, importance).apply {
                description = descriptionText
                setBypassDnd(true)
                enableVibration(true)
                setSound(null, null)
            }
            val notificationManager: NotificationManager =
                getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Register SMS Handler and SMS Channel Manager
        SimSmsHandler.register(flutterEngine, this)
        SmsChannelManager.register(flutterEngine)

        // 1. Alert Channels ('com.doritech.installer/alert' & 'com.doritech.installer/alerts')
        val alertChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SINGLE_ALERT_CHANNEL)
        alertMethodChannel = alertChannel

        val alertHandler = MethodChannel.MethodCallHandler { call, result ->
            when (call.method) {
                "getInitialAlert" -> {
                    val alert = initialAlertPayload
                    initialAlertPayload = null
                    result.success(alert)
                }
                "getInitialStatus" -> {
                    val status = initialStatusPayload
                    initialStatusPayload = null
                    result.success(status)
                }
                "getInitialZoneFault" -> {
                    val fault = initialZoneFaultPayload
                    initialZoneFaultPayload = null
                    result.success(fault)
                }
                "triggerAlert" -> {
                    val title = call.argument<String>("title") ?: "Emergency Alert"
                    val message = call.argument<String>("message") ?: "System Breach Detected"
                    showAlarmNotification(this, title, message)
                    result.success(true)
                }
                "stopActiveAlarm", "stopAlarm" -> {
                    NotificationManagerHelper.cancelAlert(this)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        alertChannel.setMethodCallHandler(alertHandler)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PLURAL_ALERT_CHANNEL).setMethodCallHandler(alertHandler)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SINGLE_ALARM_CHANNEL).setMethodCallHandler(alertHandler)

        // 2. Alarm Control Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARM_CONTROL_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "triggerAlarm" -> {
                    val title = call.argument<String>("title") ?: "Emergency Alert"
                    val message = call.argument<String>("message") ?: "System Breach Detected"
                    showAlarmNotification(this, title, message)
                    result.success(true)
                }
                "stopAlarm", "stopActiveAlarm" -> {
                    NotificationManagerHelper.cancelAlert(this)
                    result.success(true)
                }
                "isAlarmRinging" -> {
                    result.success(false)
                }
                else -> result.notImplemented()
            }
        }

        // 3. Install Source Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, INSTALL_SOURCE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isInstalledFromPlayStore" -> result.success(StoreChecker.isInstalledFromPlayStore(this))
                "getInstallerSource" -> result.success(StoreChecker.getInstallerSource(this))
                "isSideloaded" -> result.success(StoreChecker.isSideloaded(this))
                else -> result.notImplemented()
            }
        }

        // 3.1 Trusted Clock Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.doritech.installer/trusted_clock").setMethodCallHandler { call, result ->
            when (call.method) {
                "getElapsedRealtime" -> {
                    result.success(android.os.SystemClock.elapsedRealtime())
                }
                "openDateSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_DATE_SETTINGS).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        android.util.Log.e("MainActivity", "Failed to open date settings: ${e.message}")
                        result.error("SETTINGS_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 4. Permission Service Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERMISSION_SERVICE_CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAndroidSdk" -> result.success(Build.VERSION.SDK_INT)
                    "isInstalledFromPlayStore" -> result.success(StoreChecker.isInstalledFromPlayStore(this@MainActivity))
                    "getInstallerSource" -> result.success(StoreChecker.getInstallerSource(this@MainActivity))
                    "isSideloaded" -> result.success(StoreChecker.isSideloaded(this@MainActivity))
                    "isRestrictedSettingsAllowed", "isRestrictedPermissionAllowed" -> {
                        result.success(StoreChecker.isRestrictedSettingsAllowed(this@MainActivity))
                    }
                    "canUseFullScreenIntent" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                            result.success(nm?.canUseFullScreenIntent() ?: true)
                        } else {
                            result.success(true)
                        }
                    }
                    "openFullScreenIntentSettings" -> {
                        var opened = false
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            try {
                                val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                                    data = Uri.fromParts("package", packageName, null)
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                                }
                                startActivity(intent)
                                opened = true
                            } catch (e: Exception) {
                                android.util.Log.e("MainActivity", "Failed to open MANAGE_APP_USE_FULL_SCREEN_INTENT: ${e.message}")
                            }
                        }

                        if (!opened) {
                            try {
                                val intent = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION).apply {
                                    data = Uri.fromParts("package", packageName, null)
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                                }
                                startActivity(intent)
                                opened = true
                            } catch (e: Exception) {
                                android.util.Log.e("MainActivity", "Failed to open MANAGE_OVERLAY_PERMISSION: ${e.message}")
                            }
                        }

                        if (!opened) {
                            try {
                                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.fromParts("package", packageName, null)
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                                }
                                startActivity(intent)
                                opened = true
                            } catch (e: Exception) {
                                android.util.Log.e("MainActivity", "Failed to open ACTION_APPLICATION_DETAILS_SETTINGS: ${e.message}")
                            }
                        }
                        result.success(opened)
                    }
                    "openRestrictedSettingsHelp" -> {
                        try {
                            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                data = Uri.fromParts("package", packageName, null)
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("INTENT_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }

        if (initialAlertPayload != null) {
            val alertToDeliver = initialAlertPayload
            Handler(Looper.getMainLooper()).postDelayed({
                alertMethodChannel?.invokeMethod("onAlertReceived", alertToDeliver)
            }, 500)
            Handler(Looper.getMainLooper()).postDelayed({
                alertMethodChannel?.invokeMethod("onAlertReceived", alertToDeliver)
            }, 1200)
        }

        if (initialStatusPayload != null) {
            val statusToDeliver = initialStatusPayload
            Handler(Looper.getMainLooper()).postDelayed({
                alertMethodChannel?.invokeMethod("onStatusReceived", statusToDeliver)
            }, 500)
            Handler(Looper.getMainLooper()).postDelayed({
                alertMethodChannel?.invokeMethod("onStatusReceived", statusToDeliver)
            }, 1200)
        }

        if (initialZoneFaultPayload != null) {
            val faultToDeliver = initialZoneFaultPayload
            Handler(Looper.getMainLooper()).postDelayed({
                alertMethodChannel?.invokeMethod("onZoneFaultReceived", faultToDeliver)
            }, 500)
        }
    }

    companion object {
        const val NOTIF_CHANNEL_ID = "alert_channel_v5"
        private const val SINGLE_ALERT_CHANNEL = "com.doritech.installer/alert"
        private const val PLURAL_ALERT_CHANNEL = "com.doritech.installer/alerts"
        private const val SINGLE_ALARM_CHANNEL = "com.doritech.installer/alarm"
        private const val ALARM_CONTROL_CHANNEL = "com.doritech.installer/alarm_control"
        private const val INSTALL_SOURCE_CHANNEL = "com.doritech.installer/install_source"
        private const val PERMISSION_SERVICE_CHANNEL = "di_cqur/permission_service"


        private var initialAlertPayload: String? = null
        private var initialStatusPayload: Map<String, String>? = null
        private var initialZoneFaultPayload: Map<String, String>? = null
        private var alertMethodChannel: MethodChannel? = null

        @JvmStatic
        fun showAlarmNotification(context: Context, title: String, message: String) {
            NotificationManagerHelper.showAlert(context, "Panel", title, message)
        }
    }
}
