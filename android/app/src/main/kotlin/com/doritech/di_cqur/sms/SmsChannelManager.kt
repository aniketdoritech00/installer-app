package com.doritech.di_cqur.sms

import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ConcurrentLinkedQueue
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Thread-safe manager with FIFO message queueing for forwarding incoming native SMS events
 * to Flutter UI smoothly without UI freeze during bulk SMS bursts.
 * Tracks foreground state to conditionally post status notifications.
 */
object SmsChannelManager {

    private const val TAG = "SmsChannelManager"
    private const val CHANNEL_NAME = "com.doritech.di_cqur/sms_receiver"
    private const val DISPATCH_INTERVAL_MS = 60L

    private var methodChannel: MethodChannel? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val smsQueue = ConcurrentLinkedQueue<Pair<String, String>>()
    private val isDispatching = AtomicBoolean(false)

    @Volatile
    private var isAppAlive: Boolean = false

    @Volatile
    private var isForeground: Boolean = false

    @JvmStatic
    fun register(flutterEngine: FlutterEngine) {
        isAppAlive = true
        isForeground = true
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        Log.d(TAG, "Native SMS MethodChannel registered successfully. App active = true")
    }

    @JvmStatic
    fun unregister() {
        isAppAlive = false
        isForeground = false
        methodChannel = null
        Log.d(TAG, "Native SMS MethodChannel unregistered. App active = false")
    }

    @JvmStatic
    fun setAppInForeground(foreground: Boolean) {
        isForeground = foreground
        Log.d(TAG, "App foreground state updated => $isForeground")
    }

    @JvmStatic
    fun isAppInForeground(): Boolean {
        return isForeground && isAppAlive && methodChannel != null
    }

    @JvmStatic
    fun isAppActive(): Boolean {
        return isAppAlive && methodChannel != null
    }

    @JvmStatic
    fun notifySmsReceived(sender: String, body: String) {
        if (sender.isBlank() || body.isBlank()) return

        smsQueue.add(Pair(sender, body))
        Log.d(TAG, "Enqueued SMS from $sender. Queue size: ${smsQueue.size}")

        processNextInQueue()
    }

    @JvmStatic
    fun notifyCommandResolved(panelId: Long) {
        mainHandler.post {
            try {
                methodChannel?.invokeMethod("commandsChanged", mapOf("panelId" to panelId))
                Log.d(TAG, "Notified Flutter commandsChanged for panelId=$panelId")
            } catch (e: Exception) {
                Log.e(TAG, "Failed to invoke commandsChanged on Flutter MethodChannel", e)
            }
        }
    }

    private fun processNextInQueue() {
        if (!isDispatching.compareAndSet(false, true)) {
            return
        }

        dispatchLoop()
    }

    private fun dispatchLoop() {
        val nextMsg = smsQueue.poll()
        if (nextMsg == null) {
            isDispatching.set(false)
            return
        }

        mainHandler.post {
            try {
                methodChannel?.invokeMethod(
                    "onSmsReceived",
                    mapOf("sender" to nextMsg.first, "body" to nextMsg.second)
                )
                Log.d(TAG, "Forwarded queued SMS to Flutter: [${nextMsg.first}] ${nextMsg.second}")
            } catch (e: Exception) {
                Log.e(TAG, "Failed to invoke onSmsReceived on Flutter MethodChannel", e)
            }

            mainHandler.postDelayed({
                dispatchLoop()
            }, DISPATCH_INTERVAL_MS)
        }
    }
}
