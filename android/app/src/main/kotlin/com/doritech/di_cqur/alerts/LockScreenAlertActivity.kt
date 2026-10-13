package com.doritech.di_cqur.alerts

import android.app.Activity
import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.View
import android.view.WindowManager
import android.view.animation.AnimationUtils
import android.widget.ImageView
import android.widget.TextView
import com.doritech.di_cqur.MainActivity
import com.doritech.di_cqur.R

/**
 * Activity rendered over lock screen upon incoming emergency alarm SMS.
 */
class LockScreenAlertActivity : Activity() {

    private val bringToFrontHandler = Handler(Looper.getMainLooper())
    private val bringToFrontRunnable = Runnable { reassertFullScreen() }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        activeInstance = this

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                        WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                        WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                        WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }

        val km = getSystemService(KEYGUARD_SERVICE) as? KeyguardManager
        km?.requestDismissKeyguard(this, null)

        setContentView(R.layout.activity_lock_screen_alert)
        bindAlertContent()
        startAlarmSound(this)
        startIconAnimation()

        findViewById<View>(R.id.btn_dismiss)?.setOnClickListener {
            stopAlarmNotification()
            finish()
        }

        findViewById<View>(R.id.btnViewInApp)?.setOnClickListener {
            val km = getSystemService(KEYGUARD_SERVICE) as? KeyguardManager
            km?.requestDismissKeyguard(this, null)

            val sender = this@LockScreenAlertActivity.intent.getStringExtra("sender")
            val siteName = this@LockScreenAlertActivity.intent.getStringExtra("siteName")
            val body = this@LockScreenAlertActivity.intent.getStringExtra("body")

            val appIntent = Intent(this, MainActivity::class.java).apply {
                putExtra("open_alert", true)
                putExtra("sender", sender)
                putExtra("siteName", siteName)
                putExtra("body", body)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            startActivity(appIntent)
            finish()
        }
    }

    private fun bindAlertContent() {
        val siteName = intent.getStringExtra("siteName")
        val sender = intent.getStringExtra("sender") ?: "Unknown"
        val body = intent.getStringExtra("body") ?: ""

        val tvSite = findViewById<TextView>(R.id.tv_site_name)
        val tvSender = findViewById<TextView>(R.id.tv_alert_sender)
        val tvBody = findViewById<TextView>(R.id.tv_alert_body)

        tvSite?.text = siteName ?: "Emergency Security Alert"
        tvSender?.text = "Source: $sender"
        tvBody?.text = body
    }

    private fun startIconAnimation() {
        val ivIcon = findViewById<ImageView>(R.id.iv_alert_icon)
        val ivGlow = findViewById<View>(R.id.iv_icon_glow)

        try {
            val pulse = AnimationUtils.loadAnimation(this, R.anim.pulse)
            ivIcon?.startAnimation(pulse)
            ivGlow?.startAnimation(pulse)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to load pulse animation", e)
        }
    }

    private fun reassertFullScreen() {
        if (!isFinishing && !isDestroyed) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
                setShowWhenLocked(true)
                setTurnScreenOn(true)
            }
        }
    }

    private fun stopAlarmNotification() {
        stopActiveAlarm(this)
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        nm?.cancel(1001)
    }

    override fun onDestroy() {
        bringToFrontHandler.removeCallbacks(bringToFrontRunnable)
        if (activeInstance == this) {
            activeInstance = null
        }
        super.onDestroy()
    }

    companion object {
        private const val TAG = "ALARM_DEBUG"
        private var activeInstance: LockScreenAlertActivity? = null
        private var mediaPlayer: MediaPlayer? = null

        @JvmStatic
        @Synchronized
        fun startAlarmSound(context: Context) {
            if (mediaPlayer != null && mediaPlayer?.isPlaying == true) {
                return
            }
            try {
                mediaPlayer = MediaPlayer().apply {
                    val attrs = AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                    setAudioAttributes(attrs)
                    val soundUri = Uri.parse("android.resource://${context.packageName}/raw/alert_alarm")
                    setDataSource(context, soundUri)
                    isLooping = true
                    prepare()
                    start()
                }
                Log.d(TAG, "Siren audio playback started successfully.")
            } catch (e: Exception) {
                Log.e(TAG, "Error starting alarm sound", e)
            }
        }

        @JvmStatic
        @Synchronized
        fun stopActiveAlarm(context: Context? = null) {
            try {
                mediaPlayer?.let {
                    if (it.isPlaying) {
                        it.stop()
                    }
                    it.release()
                }
                mediaPlayer = null
                Log.d(TAG, "Siren audio playback stopped.")
            } catch (e: Exception) {
                Log.e(TAG, "Error stopping alarm sound", e)
            }
        }

        @JvmStatic
        @Synchronized
        fun dismissLockScreenActivity() {
            try {
                activeInstance?.let {
                    if (!it.isFinishing && !it.isDestroyed) {
                        it.finish()
                    }
                }
                activeInstance = null
            } catch (e: Exception) {
                Log.e(TAG, "Error dismissing lock screen activity", e)
            }
        }
    }
}
