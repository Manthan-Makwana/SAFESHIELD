package com.safeshield.safeshield.blocker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.safeshield.safeshield.MainActivity
import com.safeshield.safeshield.R
import com.safeshield.safeshield.data.NativeDatabase
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Battery-conscious foreground service that enforces Option 2 app-launch locks
 * while the device screen is interactive, and pauses polling immediately when the screen turns off.
 */
class AppBlockerService : Service() {

    private lateinit var nativeDb: NativeDatabase
    private var scheduler: ScheduledExecutorService? = null
    private var pollTask: ScheduledFuture<*>? = null
    private var screenReceiver: BroadcastReceiver? = null
    private val running = AtomicBoolean(false)

    override fun onCreate() {
        super.onCreate()
        nativeDb = NativeDatabase(applicationContext)
        createChannel()
        registerScreenReceiver()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopMonitoring()
            stopSelf()
            return START_NOT_STICKY
        }

        val activeCount = intent?.getIntExtra(EXTRA_ACTIVE_COUNT, 0)
            ?: AppBlockerEngine.activeLaunchBlockedRules(this).size

        if (activeCount <= 0 || !AppBlockerEngine.hasUsageAccess(this)) {
            stopMonitoring()
            stopSelf()
            return START_NOT_STICKY
        }

        startForegroundCompat(buildNotification(activeCount))
        startMonitoringIfInteractive()
        return START_STICKY
    }

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun startMonitoringIfInteractive() {
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (!pm.isInteractive) {
            pausePolling()
            return
        }
        if (running.getAndSet(true) && pollTask != null) return

        val exec = scheduler ?: Executors.newSingleThreadScheduledExecutor().also { scheduler = it }
        pollTask?.cancel(false)
        pollTask = exec.scheduleWithFixedDelay(
            {
                runCatching {
                    val active = AppBlockerEngine.activeLaunchBlockedRules(applicationContext)
                    if (active.isEmpty() || !AppBlockerEngine.hasUsageAccess(applicationContext)) {
                        stopMonitoring()
                        stopSelf()
                        return@runCatching
                    }
                    AppBlockerEngine.evaluateForegroundApp(applicationContext, nativeDb)
                }
            },
            0L,
            450L,
            TimeUnit.MILLISECONDS
        )
    }

    private fun pausePolling() {
        running.set(false)
        pollTask?.cancel(false)
        pollTask = null
    }

    private fun stopMonitoring() {
        pausePolling()
        runCatching { scheduler?.shutdownNow() }
        scheduler = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    private fun registerScreenReceiver() {
        if (screenReceiver != null) return
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                when (intent?.action) {
                    Intent.ACTION_SCREEN_OFF -> pausePolling()
                    Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> startMonitoringIfInteractive()
                }
            }
        }
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_USER_PRESENT)
        }
        ContextCompat.registerReceiver(this, receiver, filter, ContextCompat.RECEIVER_NOT_EXPORTED)
        screenReceiver = receiver
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channel = NotificationChannel(
                CHANNEL_ID,
                "SafeShield App Blocker",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Active while SafeShield monitors blocked apps on your device."
                setShowBadge(false)
            }
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(activeCount: Int): Notification {
        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(MainActivity.EXTRA_OPEN_ROUTE, "/app-blocker")
        }
        val pi = PendingIntent.getActivity(
            this,
            4001,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_shield_notification)
            .setContentTitle("SafeShield App Shield Active")
            .setContentText("Monitoring $activeCount blocked ${if (activeCount == 1) "app" else "apps"}")
            .setOngoing(true)
            .setSilent(true)
            .setContentIntent(pi)
            .build()
    }

    override fun onDestroy() {
        screenReceiver?.let { runCatching { unregisterReceiver(it) } }
        screenReceiver = null
        stopMonitoring()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        private const val ACTION_START = "com.safeshield.safeshield.APP_BLOCKER_START"
        private const val ACTION_STOP = "com.safeshield.safeshield.APP_BLOCKER_STOP"
        private const val EXTRA_ACTIVE_COUNT = "active_count"
        private const val CHANNEL_ID = "safeshield_app_blocker"
        private const val NOTIFICATION_ID = 4001

        fun startOrUpdate(context: Context, activeCount: Int) {
            val intent = Intent(context, AppBlockerService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_ACTIVE_COUNT, activeCount)
            }
            runCatching { ContextCompat.startForegroundService(context, intent) }
        }

        fun stop(context: Context) {
            val intent = Intent(context, AppBlockerService::class.java).apply {
                action = ACTION_STOP
            }
            runCatching { context.stopService(intent) }
        }
    }
}
