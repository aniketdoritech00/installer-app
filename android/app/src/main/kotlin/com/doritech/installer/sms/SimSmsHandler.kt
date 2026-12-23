package com.doritech.installer.sms

import android.Manifest
import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.SmsManager
import android.telephony.SubscriptionInfo
import android.telephony.SubscriptionManager
import androidx.core.app.ActivityCompat
import com.doritech.installer.data.local.CommandLocalDataSource
import com.doritech.installer.data.local.IncomingSmsInboxLocalDataSource
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Handles multi-SIM querying and programmatic SMS dispatch through Android Telephony.
 */
class SimSmsHandler private constructor(private val context: Context) {

    fun getSimList(): List<Map<String, Any?>> {
        val simList = mutableListOf<Map<String, Any?>>()
        return try {
            val subManager = context.getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager
                ?: return simList

            if (ActivityCompat.checkSelfPermission(context, Manifest.permission.READ_PHONE_STATE) != PackageManager.PERMISSION_GRANTED &&
                ActivityCompat.checkSelfPermission(context, Manifest.permission.READ_PHONE_NUMBERS) != PackageManager.PERMISSION_GRANTED) {
                android.util.Log.w("SimSmsHandler", "READ_PHONE_STATE/NUMBERS permission not granted for getSimList")
                return simList
            }

            val activeList: List<SubscriptionInfo>? = subManager.activeSubscriptionInfoList
            if (activeList != null) {
                for (info in activeList) {
                    val map = mutableMapOf<String, Any?>()
                    map["subId"] = info.subscriptionId
                    map["slotIndex"] = info.simSlotIndex
                    map["carrierName"] = info.carrierName?.toString() ?: ""
                    map["displayName"] = info.displayName?.toString() ?: ""
                    map["countryIso"] = info.countryIso ?: ""
                    map["number"] = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        try {
                            subManager.getPhoneNumber(info.subscriptionId)
                        } catch (e: Exception) {
                            @Suppress("DEPRECATION")
                            info.number ?: ""
                        }
                    } else {
                        @Suppress("DEPRECATION")
                        info.number ?: ""
                    }
                    simList.add(map)
                }
            }
            simList
        } catch (e: Exception) {
            android.util.Log.e("SimSmsHandler", "Failed to retrieve SIM list", e)
            simList
        }
    }

    fun getPendingIncomingSms(): List<Map<String, Any?>> =
        IncomingSmsInboxLocalDataSource.getPending(context).map { sms ->
            mapOf(
                "id" to sms.id,
                "sender" to sms.sender,
                "body" to sms.body
            )
        }

    fun acknowledgeIncomingSms(id: Long): Boolean =
        IncomingSmsInboxLocalDataSource.acknowledge(context, id)

    fun sendSmsFromSim(phoneNumber: String, message: String, subId: Int, messageId: String?): Boolean {
        return try {
            val cleanPhone = phoneNumber.trim().replace(" ", "").replace("-", "")
            android.util.Log.d("SimSmsHandler", "sendSmsFromSim: target=$cleanPhone, subId=$subId, messageId=$messageId")

            val smsManager: SmsManager = try {
                if (subId > 0) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        val baseManager = context.getSystemService(SmsManager::class.java)
                        baseManager?.createForSubscriptionId(subId)
                            ?: @Suppress("DEPRECATION") SmsManager.getSmsManagerForSubscriptionId(subId)
                    } else {
                        @Suppress("DEPRECATION")
                        SmsManager.getSmsManagerForSubscriptionId(subId)
                    }
                } else {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        context.getSystemService(SmsManager::class.java)
                            ?: @Suppress("DEPRECATION") SmsManager.getDefault()
                    } else {
                        @Suppress("DEPRECATION")
                        SmsManager.getDefault()
                    }
                }
            } catch (e: Exception) {
                android.util.Log.w("SimSmsHandler", "Failed to resolve SmsManager for subId=$subId, falling back to default", e)
                @Suppress("DEPRECATION")
                SmsManager.getDefault()
            }

            val sentIntent = Intent(ACTION_SMS_SENT).apply {
                setPackage(context.packageName)
                putExtra("messageId", messageId)
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val sentPI = PendingIntent.getBroadcast(
                context,
                (System.currentTimeMillis() % 100000).toInt(),
                sentIntent,
                flags
            )

            val parts = smsManager.divideMessage(message)
            android.util.Log.d("SimSmsHandler", "Message divided into ${parts.size} parts")
            if (parts.size > 1) {
                val sentIntents = ArrayList<PendingIntent>().apply {
                    add(sentPI)
                    for (i in 1 until parts.size) add(sentPI)
                }
                smsManager.sendMultipartTextMessage(cleanPhone, null, parts, sentIntents, null)
            } else {
                smsManager.sendTextMessage(cleanPhone, null, message, sentPI, null)
            }
            android.util.Log.d("SimSmsHandler", "SMS dispatch call succeeded to $cleanPhone")
            true
        } catch (e: Exception) {
            android.util.Log.e("SimSmsHandler", "Failed to send SMS: ${e.message}", e)
            false
        }
    }

    companion object {
        private const val CHANNEL = "sim_sms_channel"
        private const val ACTION_SMS_SENT = "com.doritech.installer.SMS_SENT"
        private var staticChannel: MethodChannel? = null

        @JvmStatic
        fun register(flutterEngine: FlutterEngine, context: Context) {
            val handler = SimSmsHandler(context.applicationContext)
            val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            staticChannel = channel

            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSimList" -> result.success(handler.getSimList())
                    "getPendingIncomingSms" -> {
                        try {
                            result.success(handler.getPendingIncomingSms())
                        } catch (error: Exception) {
                            result.error("INBOX_READ_FAILED", error.message, null)
                        }
                    }
                    "acknowledgeIncomingSms" -> {
                        val id = call.argument<Any>("id")?.toString()?.toLongOrNull()
                        if (id == null) {
                            result.error("INVALID_ARGS", "Missing incoming SMS id", null)
                        } else {
                            try {
                                result.success(handler.acknowledgeIncomingSms(id))
                            } catch (error: Exception) {
                                result.error("INBOX_ACK_FAILED", error.message, null)
                            }
                        }
                    }
                    "sendSms" -> {
                        val phoneNumber = call.argument<String>("phoneNumber")
                        val message = call.argument<String>("message")
                        val subId = call.argument<Int>("subId") ?: -1
                        val messageId = call.argument<String>("messageId")

                        if (phoneNumber.isNullOrBlank() || message.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "Missing required SMS parameters (phone or message)", null)
                            return@setMethodCallHandler
                        }

                        val success = handler.sendSmsFromSim(phoneNumber, message, subId, messageId)
                        result.success(success)
                    }
                    "scheduleCommandTimeout" -> {
                        val commandId = call.argument<Any>("commandId")?.toString()?.toLongOrNull() ?: -1L
                        val panelId = call.argument<Any>("panelId")?.toString()?.toLongOrNull() ?: -1L
                        val deadlineAt = call.argument<Any>("deadlineAt")?.toString()?.toLongOrNull() ?: -1L
                        if (commandId != -1L && panelId != -1L && deadlineAt != -1L) {
                            try {
                                CommandRetryReceiver.scheduleCommandTimeout(
                                    context.applicationContext,
                                    commandId,
                                    panelId,
                                    deadlineAt
                                )
                                result.success(true)
                            } catch (error: Exception) {
                                android.util.Log.e("SimSmsHandler", "Failed to start native command retry monitoring", error)
                                result.error("RETRY_MONITOR_START_FAILED", error.message, null)
                            }
                        } else {
                            result.success(false)
                        }
                    }
                    "cancelCommandTimeout" -> {
                        val panelId = call.argument<Any>("panelId")?.toString()?.toLongOrNull() ?: -1L
                        if (panelId != -1L) {
                            CommandRetryReceiver.cancelAlarm(context.applicationContext, panelId)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "cancelCommandNotification" -> {
                        val commandId = call.argument<Any>("commandId")?.toString()?.toLongOrNull()
                        if (commandId != null) {
                            com.doritech.installer.presentation.notifications.NotificationManagerHelper
                                .cancelCommandNotification(context.applicationContext, commandId)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "checkActiveCommands" -> {
                        try {
                            val appContext = context.applicationContext
                            CommandRetryReceiver.processAllActiveCommands(appContext)
                            if (CommandLocalDataSource.getAllActiveCommands(appContext).isNotEmpty()) {
                                CommandRetryService.startMonitoring(appContext)
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            android.util.Log.e("SimSmsHandler", "Failed to resume native command retries", e)
                            result.error("RETRY_RESUME_FAILED", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

            registerStatusReceivers(context.applicationContext)
        }

        private fun registerStatusReceivers(appContext: Context) {
            val sentReceiver = object : BroadcastReceiver() {
                override fun onReceive(ctx: Context?, intent: Intent?) {
                    val messageId = intent?.getStringExtra("messageId")
                    val status = if (resultCode == Activity.RESULT_OK) "SENT" else "SENT_FAILED"
                    android.util.Log.d("SimSmsHandler", "ACTION_SMS_SENT received: status=$status, resultCode=$resultCode, messageId=$messageId")
                    notifyDart(messageId, status)
                }
            }

            val filter = IntentFilter(ACTION_SMS_SENT)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                appContext.registerReceiver(sentReceiver, filter, Context.RECEIVER_EXPORTED)
            } else {
                appContext.registerReceiver(sentReceiver, filter)
            }
        }

        private fun notifyDart(messageId: String?, status: String) {
            if (messageId != null) {
                staticChannel?.invokeMethod("onSmsStatus", mapOf("messageId" to messageId, "status" to status))
            }
        }
    }
}
