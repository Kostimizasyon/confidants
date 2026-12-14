package com.tozaring.confidants

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat

class ModelDownloadForegroundService : Service() {
    companion object {
        const val CHANNEL_ID = "confidants_model_download_channel"
        const val NOTIFICATION_ID = 4402
        const val COMPLETE_NOTIFICATION_ID = 4403
        private const val CANCEL_REQUEST_CODE = 4410
        private const val OPEN_CHAT_REQUEST_CODE = 4411
        private const val ACCENT_BLUE_COLOR = 0xFF415A77.toInt()

        const val ACTION_START_OR_UPDATE = "com.tozaring.confidants.START_OR_UPDATE_DOWNLOAD"
        const val ACTION_STOP = "com.tozaring.confidants.STOP_DOWNLOAD"
        const val ACTION_CANCEL_FROM_NOTIFICATION = "com.tozaring.confidants.CANCEL_DOWNLOAD_FROM_NOTIF"

        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
        const val EXTRA_PROGRESS = "progress"
        const val EXTRA_CHANNEL_NAME = "channelName"
        const val EXTRA_CHANNEL_DESC = "channelDescription"
        const val EXTRA_CANCEL_LABEL = "cancelLabel"
        const val EXTRA_COMPLETED_TITLE = "completedTitle"
        const val EXTRA_COMPLETED_BODY = "completedBody"
        const val EXTRA_OPEN_TAB = "open_tab"

        @Volatile
        var onCancelRequested: (() -> Unit)? = null

        fun ensureChannel(
            context: Context,
            channelName: String? = null,
            channelDescription: String? = null
        ) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val manager =
                    context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                val resolvedName = channelName?.takeIf { it.isNotBlank() } ?: "AI Model Downloads"
                val resolvedDesc = channelDescription?.takeIf { it.isNotBlank() }
                    ?: "Progress notifications while downloading local AI models"
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    resolvedName,
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = resolvedDesc
                    setShowBadge(false)
                }
                manager.createNotificationChannel(channel)
            }
        }
    }

    private var wakeLock: PowerManager.WakeLock? = null
    private var isForegroundStarted = false

    override fun onCreate() {
        super.onCreate()
        ensureChannel(this)
        acquireWakeLock()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val channelName = intent?.getStringExtra(EXTRA_CHANNEL_NAME)
        val channelDesc = intent?.getStringExtra(EXTRA_CHANNEL_DESC)
        if (!channelName.isNullOrBlank() || !channelDesc.isNullOrBlank()) {
            ensureChannel(this, channelName, channelDesc)
        }

        when (intent?.action) {
            ACTION_CANCEL_FROM_NOTIFICATION -> {
                stopForegroundCompat()
                Handler(Looper.getMainLooper()).post {
                    onCancelRequested?.invoke()
                }
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_STOP -> {
                val completedTitle = intent.getStringExtra(EXTRA_COMPLETED_TITLE)
                val completedBody = intent.getStringExtra(EXTRA_COMPLETED_BODY)
                stopForegroundCompat()
                if (!completedTitle.isNullOrBlank() && !completedBody.isNullOrBlank()) {
                    showFinishedNotification(completedTitle, completedBody)
                }
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_START_OR_UPDATE -> {
                val title = intent.getStringExtra(EXTRA_TITLE) ?: "Downloading AI Model"
                val body = intent.getStringExtra(EXTRA_BODY) ?: ""
                val progress = intent.getIntExtra(EXTRA_PROGRESS, 0).coerceIn(0, 100)
                val cancelLabel =
                    intent.getStringExtra(EXTRA_CANCEL_LABEL)?.takeIf { it.isNotBlank() } ?: "Cancel"
                val notification = buildProgressNotification(title, body, progress, cancelLabel)

                if (!isForegroundStarted) {
                    isForegroundStarted = true
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            startForeground(
                                NOTIFICATION_ID,
                                notification,
                                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
                            )
                        } else {
                            startForeground(NOTIFICATION_ID, notification)
                        }
                    } catch (_: Exception) {
                        val manager =
                            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                        manager.notify(NOTIFICATION_ID, notification)
                    }
                } else {
                    val manager =
                        getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    manager.notify(NOTIFICATION_ID, notification)
                }
            }
        }
        return START_NOT_STICKY
    }

    private fun buildProgressNotification(
        title: String,
        body: String,
        progress: Int,
        cancelLabel: String
    ): Notification {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = if (launchIntent != null) {
            PendingIntent.getActivity(
                this,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        } else {
            null
        }

        val cancelIntent = Intent(this, ModelDownloadForegroundService::class.java).apply {
            action = ACTION_CANCEL_FROM_NOTIFICATION
        }
        val cancelPendingIntent = PendingIntent.getService(
            this,
            CANCEL_REQUEST_CODE,
            cancelIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_confidants)
            .setColor(ACCENT_BLUE_COLOR)
            .setContentTitle(title)
            .setContentText(body)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setProgress(100, progress, false)
            .setContentIntent(pendingIntent)
            .addAction(0, cancelLabel, cancelPendingIntent)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .build()
    }

    private fun showFinishedNotification(title: String, body: String) {
        try {
            val openChatIntent = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(EXTRA_OPEN_TAB, "chat")
            }
            val openChatPendingIntent = PendingIntent.getActivity(
                this,
                OPEN_CHAT_REQUEST_CODE,
                openChatIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val notification = NotificationCompat.Builder(this, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_stat_confidants)
                .setColor(ACCENT_BLUE_COLOR)
                .setContentTitle(title)
                .setContentText(body)
                .setContentIntent(openChatPendingIntent)
                .setAutoCancel(true)
                .build()
            manager.notify(COMPLETE_NOTIFICATION_ID, notification)
        } catch (_: Exception) {
            // Ignore if notifications are disabled
        }
    }

    private fun acquireWakeLock() {
        try {
            if (wakeLock == null) {
                val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
                wakeLock = powerManager.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK,
                    "Confidants::ModelDownloadWakeLock"
                ).apply {
                    setReferenceCounted(false)
                    acquire(30 * 60 * 1000L) // Up to 30 minutes max
                }
            }
        } catch (_: Exception) {
            // Ignore WakeLock errors
        }
    }

    private fun releaseWakeLock() {
        try {
            wakeLock?.let {
                if (it.isHeld) {
                    it.release()
                }
            }
            wakeLock = null
        } catch (_: Exception) {
            // Ignore WakeLock release errors
        }
    }

    private fun stopForegroundCompat() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.cancel(NOTIFICATION_ID)
        } catch (_: Exception) {
            // Ignore
        }
        isForegroundStarted = false
    }

    override fun onDestroy() {
        releaseWakeLock()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
