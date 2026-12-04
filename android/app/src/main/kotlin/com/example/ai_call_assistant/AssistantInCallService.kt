package com.example.ai_call_assistant

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.telecom.Call
import android.telecom.InCallService

class AssistantInCallService : InCallService() {
    override fun onCallAdded(call: Call) {
        super.onCallAdded(call)
        TelecomCallRegistry.add(call)
        showCallNotification(call)
    }

    override fun onCallRemoved(call: Call) {
        TelecomCallRegistry.remove(call)
        if (calls.isEmpty()) {
            getSystemService(NotificationManager::class.java)
                .cancel(CALL_NOTIFICATION_ID)
        }
        super.onCallRemoved(call)
    }

    private fun showCallNotification(call: Call) {
        val notificationManager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notificationManager.createNotificationChannel(
                NotificationChannel(
                    CALL_NOTIFICATION_CHANNEL,
                    "Call controls",
                    NotificationManager.IMPORTANCE_HIGH,
                ),
            )
        }

        val openAppIntent = PendingIntent.getActivity(
            this,
            CALL_NOTIFICATION_ID,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val stateText = if (call.state == Call.STATE_RINGING) {
            "Open DHINADTS to answer or decline manually."
        } else {
            "Open DHINADTS to manage this call."
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CALL_NOTIFICATION_CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        notificationManager.notify(
            CALL_NOTIFICATION_ID,
            builder
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("Call in progress")
                .setContentText(stateText)
                .setCategory(Notification.CATEGORY_CALL)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setContentIntent(openAppIntent)
                .setOngoing(true)
                .build(),
        )
    }

    private companion object {
        const val CALL_NOTIFICATION_CHANNEL = "telecom_call_controls"
        const val CALL_NOTIFICATION_ID = 7813
    }
}