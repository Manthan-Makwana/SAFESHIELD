package com.safeshield.safeshield.update

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.safeshield.safeshield.MainActivity
import com.safeshield.safeshield.R

/**
 * Shared Android notification helper for SafeShield's GitHub-backed in-app updater.
 * Ensures both WorkManager background checks and foreground update checks / downloads
 * surface consistent, real-time system notifications when POST_NOTIFICATIONS is granted.
 */
object AppUpdateNotifier {

    const val CHANNEL_UPDATES = "safeshield_updates"
    private const val NOTIFICATION_ID_UPDATE_AVAILABLE = 3001
    private const val NOTIFICATION_ID_DOWNLOAD_STATUS = 3002

    fun hasNotificationPermission(context: Context): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
    }

    private fun ensureChannel(context: Context): NotificationManager {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_UPDATES,
                "SafeShield App Updates",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Notifications when a new SafeShield application version or APK update status is ready."
            }
            nm.createNotificationChannel(channel)
        }
        return nm
    }

    private fun openUpdatesIntent(context: Context, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(MainActivity.EXTRA_OPEN_ROUTE, "/app-updates")
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    fun showUpdateAvailable(
        context: Context,
        versionName: String,
        releaseNotes: String,
        mandatory: Boolean
    ) {
        if (!hasNotificationPermission(context)) return
        val nm = ensureChannel(context)
        val openPendingIntent = openUpdatesIntent(context, NOTIFICATION_ID_UPDATE_AVAILABLE)

        val title = if (mandatory) {
            "Important Update: SafeShield v$versionName"
        } else {
            "SafeShield v$versionName Available"
        }
        val body = if (releaseNotes.isNotBlank()) {
            releaseNotes
        } else {
            "SafeShield v$versionName is ready to download and install."
        }

        val notification = NotificationCompat.Builder(context, CHANNEL_UPDATES)
            .setSmallIcon(R.drawable.ic_shield_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setAutoCancel(true)
            .setContentIntent(openPendingIntent)
            .addAction(
                R.drawable.ic_shield_notification,
                "Update Now",
                openPendingIntent
            )
            .build()

        nm.notify(NOTIFICATION_ID_UPDATE_AVAILABLE, notification)
    }

    fun showDownloadProgress(context: Context, percent: Int) {
        if (!hasNotificationPermission(context)) return
        val nm = ensureChannel(context)
        val pct = percent.coerceIn(0, 100)
        val notification = NotificationCompat.Builder(context, CHANNEL_UPDATES)
            .setSmallIcon(R.drawable.ic_shield_notification)
            .setContentTitle("Downloading SafeShield Update")
            .setContentText("Verifying SHA-256 package... $pct%")
            .setProgress(100, pct, pct <= 0)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(openUpdatesIntent(context, NOTIFICATION_ID_DOWNLOAD_STATUS))
            .build()
        nm.notify(NOTIFICATION_ID_DOWNLOAD_STATUS, notification)
    }

    fun showInstallPermissionRequired(context: Context) {
        if (!hasNotificationPermission(context)) return
        val nm = ensureChannel(context)
        val openPendingIntent = openUpdatesIntent(context, NOTIFICATION_ID_DOWNLOAD_STATUS)
        val notification = NotificationCompat.Builder(context, CHANNEL_UPDATES)
            .setSmallIcon(R.drawable.ic_shield_notification)
            .setContentTitle("Update Verified — Install Ready")
            .setContentText("Tap to allow SafeShield to install updates and complete installation.")
            .setAutoCancel(true)
            .setContentIntent(openPendingIntent)
            .build()
        nm.notify(NOTIFICATION_ID_DOWNLOAD_STATUS, notification)
    }

    fun showDownloadFailed(context: Context, message: String) {
        if (!hasNotificationPermission(context)) return
        val nm = ensureChannel(context)
        val openPendingIntent = openUpdatesIntent(context, NOTIFICATION_ID_DOWNLOAD_STATUS)
        val notification = NotificationCompat.Builder(context, CHANNEL_UPDATES)
            .setSmallIcon(R.drawable.ic_shield_notification)
            .setContentTitle("SafeShield Update Failed")
            .setContentText(message)
            .setStyle(NotificationCompat.BigTextStyle().bigText(message))
            .setAutoCancel(true)
            .setContentIntent(openPendingIntent)
            .build()
        nm.notify(NOTIFICATION_ID_DOWNLOAD_STATUS, notification)
    }

    fun dismissDownloadNotification(context: Context) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(NOTIFICATION_ID_DOWNLOAD_STATUS)
    }
}
