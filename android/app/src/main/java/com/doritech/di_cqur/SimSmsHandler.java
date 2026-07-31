package com.doritech.di_cqur;

import android.Manifest;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.os.Build;
import android.telephony.SmsManager;
import android.telephony.SubscriptionInfo;
import android.telephony.SubscriptionManager;
import androidx.core.app.ActivityCompat;
import androidx.annotation.NonNull;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class SimSmsHandler {

    private static final String CHANNEL = "sim_sms_channel";
    private static final String ACTION_SMS_SENT = "com.doritech.di_cqur.SMS_SENT";
    private static final String ACTION_SMS_DELIVERED = "com.doritech.di_cqur.SMS_DELIVERED";

    private final Context context;
    private static MethodChannel staticChannel; // for status callbacks

    private SimSmsHandler(Context context) {
        this.context = context.getApplicationContext();
    }

    public static void register(@NonNull FlutterEngine flutterEngine, @NonNull Context context) {
        SimSmsHandler handler = new SimSmsHandler(context);

        MethodChannel channel =
                new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL);
        staticChannel = channel;

        channel.setMethodCallHandler((call, result) -> {
            switch (call.method) {
                case "getSimList":
                    result.success(handler.getSimList());
                    break;

                case "sendSms": {
                    String phoneNumber = call.argument("phoneNumber");
                    String message = call.argument("message");
                    Integer subId = call.argument("subId");
                    String messageId = call.argument("messageId");

                    if (phoneNumber == null || phoneNumber.trim().isEmpty()
                            || message == null || message.trim().isEmpty()
                            || subId == null) {
                        result.error("INVALID_ARGS", "phoneNumber, message and subId are required and message cannot be empty", null);
                        return;
                    }

                    boolean success = handler.sendSmsFromSim(phoneNumber, message, subId, messageId);
                    result.success(success);
                    break;
                }

                default:
                    result.notImplemented();
            }
        });

        registerStatusReceivers(context.getApplicationContext());
    }

    private static void registerStatusReceivers(Context appContext) {
        BroadcastReceiver sentReceiver = new BroadcastReceiver() {
            @Override
            public void onReceive(Context ctx, Intent intent) {
                String messageId = intent.getStringExtra("messageId");
                String status;
                switch (getResultCode()) {
                    case android.app.Activity.RESULT_OK:
                        status = "SENT";
                        break;
                    default:
                        status = "SENT_FAILED";
                }
                notifyDart(messageId, status);
            }
        };

        BroadcastReceiver deliveredReceiver = new BroadcastReceiver() {
            @Override
            public void onReceive(Context ctx, Intent intent) {
                String messageId = intent.getStringExtra("messageId");
                String status;
                switch (getResultCode()) {
                    case android.app.Activity.RESULT_OK:
                        status = "DELIVERED";
                        break;
                    default:
                        status = "DELIVERED_FAILED";
                }
                notifyDart(messageId, status);
            }
        };

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            appContext.registerReceiver(sentReceiver, new IntentFilter(ACTION_SMS_SENT), Context.RECEIVER_EXPORTED);
            appContext.registerReceiver(deliveredReceiver, new IntentFilter(ACTION_SMS_DELIVERED), Context.RECEIVER_EXPORTED);
        } else {
            appContext.registerReceiver(sentReceiver, new IntentFilter(ACTION_SMS_SENT));
            appContext.registerReceiver(deliveredReceiver, new IntentFilter(ACTION_SMS_DELIVERED));
        }
    }

    private static void notifyDart(String messageId, String status) {
        if (staticChannel == null) return;
        Map<String, Object> data = new HashMap<>();
        data.put("messageId", messageId);
        data.put("status", status);
        staticChannel.invokeMethod("onSmsStatus", data);
    }

    private List<Map<String, Object>> getSimList() {
        List<Map<String, Object>> simList = new ArrayList<>();

        if (ActivityCompat.checkSelfPermission(context, Manifest.permission.READ_PHONE_STATE)
                != PackageManager.PERMISSION_GRANTED) {
            return simList;
        }

        SubscriptionManager subManager =
                (SubscriptionManager) context.getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE);
        if (subManager == null) return simList;

        List<SubscriptionInfo> subs = subManager.getActiveSubscriptionInfoList();
        if (subs == null) return simList;

        boolean hasPhoneNumberPermission = ActivityCompat.checkSelfPermission(
                context, Manifest.permission.READ_PHONE_NUMBERS) == PackageManager.PERMISSION_GRANTED;

        for (SubscriptionInfo info : subs) {
            Map<String, Object> simData = new HashMap<>();
            simData.put("subId", info.getSubscriptionId());
            simData.put("slotIndex", info.getSimSlotIndex());
            simData.put("carrierName",
                    info.getCarrierName() != null ? info.getCarrierName().toString() : "Unknown");
            simData.put("displayName",
                    info.getDisplayName() != null
                            ? info.getDisplayName().toString()
                            : "SIM " + (info.getSimSlotIndex() + 1));

            // ===== ADDED: phone number (may be empty on many devices/carriers) =====
            String phoneNumber = "";
            if (hasPhoneNumberPermission) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        // Newer API — more reliable on Android 13+
                        phoneNumber = subManager.getPhoneNumber(info.getSubscriptionId());
                    } else {
                        // Deprecated but works pre-Android 13
                        phoneNumber = info.getNumber();
                    }
                } catch (Exception e) {
                    phoneNumber = "";
                }
            }
            simData.put("phoneNumber", phoneNumber != null ? phoneNumber : "");

            simList.add(simData);
        }
        return simList;
    }
    private boolean sendSmsFromSim(String phoneNumber, String message, int subId, String messageId) {
        if (ActivityCompat.checkSelfPermission(context, Manifest.permission.SEND_SMS)
                != PackageManager.PERMISSION_GRANTED) {
            return false;
        }

        try {
            SmsManager smsManager = SmsManager.getSmsManagerForSubscriptionId(subId);

            int piFlags = PendingIntent.FLAG_UPDATE_CURRENT;

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                piFlags |= PendingIntent.FLAG_IMMUTABLE;
            }

            Intent sentIntent = new Intent(ACTION_SMS_SENT);
            sentIntent.putExtra("messageId", messageId);
            PendingIntent sentPI = PendingIntent.getBroadcast(context, messageId.hashCode(), sentIntent, piFlags);

            Intent deliveredIntent = new Intent(ACTION_SMS_DELIVERED);
            deliveredIntent.putExtra("messageId", messageId);
            PendingIntent deliveredPI = PendingIntent.getBroadcast(context, messageId.hashCode() + 1, deliveredIntent, piFlags);

            ArrayList<String> parts = smsManager.divideMessage(message);
            if (parts.size() > 1) {
                ArrayList<PendingIntent> sentIntents = new ArrayList<>();
                ArrayList<PendingIntent> deliveredIntents = new ArrayList<>();
                for (int i = 0; i < parts.size(); i++) {
                    sentIntents.add(sentPI);
                    deliveredIntents.add(deliveredPI);
                }
                smsManager.sendMultipartTextMessage(phoneNumber, null, parts, sentIntents, deliveredIntents);
            } else {
                smsManager.sendTextMessage(phoneNumber, null, message, sentPI, deliveredPI);
            }
            return true;
        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }
}