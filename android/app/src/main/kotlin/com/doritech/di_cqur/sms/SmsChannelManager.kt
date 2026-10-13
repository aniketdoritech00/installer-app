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
 */
object SmsChannelManager {

    private const val TAG = "SmsChannelManager"
    private const val CHANNEL_NAME = "com.doritech.di_cqur/sms_receiver"
    private const val DISPATCH_INTERVAL_MS = 60L // 60ms delay between bulk messages for smooth Flutter UI

    private var methodChannel: MethodChannel? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val smsQueue = ConcurrentLinkedQueue<Pair<String, String>>()
    private val isDispatching = AtomicBoolean(false)

    @JvmStatic
    fun register(flutterEngine: FlutterEngine) {
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        Log.d(TAG, "Native SMS MethodChannel registered successfully.")
    }

    @JvmStatic
    fun notifySmsReceived(sender: String, body: String) {
        if (sender.isBlank() || body.isBlank()) return

        // 1. Enqueue message
        smsQueue.add(Pair(sender, body))
        Log.d(TAG, "Enqueued SMS from $sender. Queue size: ${smsQueue.size}")

        // 2. Trigger FIFO queue processor loop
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
            return // Already dispatching loop running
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

            // Schedule next message dispatch after small delay to keep Flutter UI buttery smooth
            mainHandler.postDelayed({
                dispatchLoop()
            }, DISPATCH_INTERVAL_MS)
        }
    }
}
