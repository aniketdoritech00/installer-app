
package com.doritech.di_cqur;
import android.media.MediaPlayer;
import android.media.AudioManager;
import android.content.Intent;
import android.media.AudioAttributes;
import androidx.annotation.NonNull;
import android.media.AudioAttributes;
import io.flutter.embedding.engine.FlutterEngine;
import android.app.Activity;
import android.app.KeyguardManager;
import android.app.NotificationManager;
import android.content.Context;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.view.WindowManager;
import android.widget.Button;
import android.widget.TextView;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;
import android.view.View;

import android.view.animation.Animation;
import android.view.animation.AnimationUtils;
import android.widget.ImageView;

public class LockScreenAlertActivity extends Activity {
    private static LockScreenAlertActivity activeInstance;
    private Handler bringToFrontHandler = new Handler(Looper.getMainLooper());
    private Runnable bringToFrontRunnable = this::reassertFullScreen;
    private static final String TAG = "ALARM_DEBUG";
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        activeInstance = this;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true);
            setTurnScreenOn(true);
        } else {
            getWindow().addFlags(
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED
                            | WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
                            | WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                            | WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD);
        }

        KeyguardManager km = (KeyguardManager) getSystemService(KEYGUARD_SERVICE);
        km.requestDismissKeyguard(this, null);

        setContentView(R.layout.activity_lock_screen_alert);
        bindAlertContent();
        startAlarmSound(this);
        startIconAnimation();

        findViewById(R.id.btn_dismiss).setOnClickListener(v -> {
            stopAlarmNotification();
            finish();
        });
        findViewById(R.id.btnViewInApp).setOnClickListener(v -> {
            stopAlarmNotification();
            Intent intent = new Intent(this, MainActivity.class);
            intent.putExtra("open_alert", true);
            intent.putExtra("sender", getIntent().getStringExtra("sender"));
            intent.putExtra("siteName", getIntent().getStringExtra("siteName"));
            intent.putExtra("body", getIntent().getStringExtra("body"));
            intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
            startActivity(intent);
            finish();
        });
    }

    private void startIconAnimation() {
        ImageView ivIcon = findViewById(R.id.iv_alert_icon);
        View ivGlow = findViewById(R.id.iv_icon_glow);
        
        Animation pulse = AnimationUtils.loadAnimation(this, R.anim.pulse);
        
        if (ivIcon != null) {
            ivIcon.startAnimation(pulse);
        }
        
        if (ivGlow != null) {
            // Slight delay or different speed for glow to make it dynamic
            ivGlow.startAnimation(pulse);
        }
    }

    private static MediaPlayer mediaPlayer;

    public static synchronized void startAlarmSound(Context context) {
        if (mediaPlayer != null && mediaPlayer.isPlaying()) {
            return;
        }
        try {
            mediaPlayer = new MediaPlayer();

            AudioAttributes attrs = new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build();
            mediaPlayer.setAudioAttributes(attrs);

            Uri soundUri = Uri.parse("android.resource://" + context.getPackageName() + "/" + R.raw.alert_alarm);
            mediaPlayer.setDataSource(context, soundUri);

            mediaPlayer.setLooping(true);

            mediaPlayer.setOnCompletionListener(mp -> {
                try {
                    mp.seekTo(0);
                    mp.start();
                } catch (IllegalStateException e) {
                    Log.e(TAG, "Failed to restart alarm sound after completion", e);
                }
            });

            mediaPlayer.prepare();
            mediaPlayer.start();
        } catch (Exception e) {
            Log.e(TAG, "Failed to start alarm sound", e);
        }
    }

    public static synchronized void stopActiveAlarm(Context context) {
        if (mediaPlayer != null) {
            try {
                if (mediaPlayer.isPlaying()) {
                    mediaPlayer.stop();
                }
            } catch (Exception e) {
                Log.e(TAG, "Failed to stop media player", e);
            } finally {
                mediaPlayer.release();
                mediaPlayer = null;
            }
        }
        if (activeInstance != null) {
            activeInstance.finish();
        }
        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        nm.cancelAll();
    }

    public void stopAlarmNotification() {
        stopActiveAlarm(this);
    }
    private void bindAlertContent() {
        Intent in = getIntent();
        String sender   = in.getStringExtra("sender");
        String siteName = in.getStringExtra("siteName");
        String body     = in.getStringExtra("body");
        if (body == null) body = in.getStringExtra("message"); // covers the MainActivity.showAlarmNotification path

        String displayName = (siteName != null && !siteName.isEmpty()) ? siteName : sender;

        TextView tvSender = findViewById(R.id.tv_sender);
        TextView tvBody   = findViewById(R.id.tvBody);
        if (tvSender != null) tvSender.setText(displayName);
        if (tvBody   != null) tvBody.setText(body);
    }
    private void reassertFullScreen() {
        if (mediaPlayer != null && mediaPlayer.isPlaying()) {
            Intent intent = new Intent(this, LockScreenAlertActivity.class);
            intent.putExtra("sender", getIntent().getStringExtra("sender"));
            intent.putExtra("siteName", getIntent().getStringExtra("siteName"));
            intent.putExtra("body", getIntent().getStringExtra("body"));
            intent.setFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK
                            | Intent.FLAG_ACTIVITY_SINGLE_TOP
                            | Intent.FLAG_ACTIVITY_REORDER_TO_FRONT);
            startActivity(intent);
        }
    }
    @Override
    protected void onDestroy() {
        bringToFrontHandler.removeCallbacks(bringToFrontRunnable);
        if (activeInstance == this) activeInstance = null;
        super.onDestroy();
    }

    @Override
    protected void onStart() {
        super.onStart();
        Log.d(TAG, "onStart()");
    }

    @Override
    protected void onResume() {
        super.onResume();
        Log.d(TAG, "onResume()");
        bringToFrontHandler.removeCallbacks(bringToFrontRunnable);
    }

    @Override
    protected void onPause() {
        super.onPause();
        Log.d(TAG, "onPause()");
        bringToFrontHandler.postDelayed(bringToFrontRunnable, 1200);
    }

    @Override
    protected void onStop() {
        super.onStop();
        Log.d(TAG, "onStop()");
    }
//    @Override
//    protected void onStart() {
//        super.onStart();
//        Log.d(TAG, "onStart()");
//    }
//
//    @Override
//    protected void onResume() {
//        super.onResume();
//        Log.d(TAG, "onResume()");
//    }
//
//    @Override
//    protected void onPause() {
//        super.onPause();
//        Log.d(TAG, "onPause()");
//    }
//
//    @Override
//    protected void onStop() {
//        super.onStop();
//        Log.d(TAG, "onStop()");
//    }

}

