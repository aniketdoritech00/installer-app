package com.doritech.di_cqur;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.telephony.SmsMessage;
import android.os.Bundle;
import com.doritech.di_cqur.LockScreenAlertActivity;

public class SmsReceiver extends BroadcastReceiver {

    @Override
    public void onReceive(Context context, Intent intent) {
        Bundle bundle = intent.getExtras();
        if (bundle == null) return;

        Object[] pdus = (Object[]) bundle.get("pdus");
        if (pdus == null) return;

        StringBuilder fullMessage = new StringBuilder();
        String sender = "";
        for (Object pdu : pdus) {
            SmsMessage sms = SmsMessage.createFromPdu((byte[]) pdu);
            fullMessage.append(sms.getMessageBody());
            sender = sms.getOriginatingAddress();
        }

//        String body = fullMessage.toString();
//        if (isAlert(body)) {
//            NotificationHelper.showAlert(context, sender, body);
//        }
        String body = fullMessage.toString();
        if (isAlert(body)) {
            String siteName = SiteLookupHelper.resolveSiteName(context, sender);
            if (siteName != null) {
                NotificationHelper.showAlert(context, sender, siteName, body);
            }
        }
        if (isReset(body)) {
            String siteName = SiteLookupHelper.resolveSiteName(context, sender);
            if (siteName != null) {
                LockScreenAlertActivity.stopActiveAlarm(context);

            }
        }
    }

    private boolean isAlert(String body) {
        String lower = body.toLowerCase();
        if (!lower.contains("digitals alert:") )return  false;
        // Replace with your real classification logic / keyword list
        return lower.contains("alarm ->") || lower.contains("warning")
                || lower.contains("emergency") || lower.contains("breach");
    }
    private boolean isReset(String body) {
        String lower = body.toLowerCase();
        if (!lower.contains("digitals alert:") )return  false;
        // Replace with your real classification logic / keyword list
        return lower.contains("system reset");
    }
}