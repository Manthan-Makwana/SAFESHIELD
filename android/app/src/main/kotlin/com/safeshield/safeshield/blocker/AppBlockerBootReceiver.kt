package com.safeshield.safeshield.blocker

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Restores SafeShield's App Blocker foreground monitor on device reboot or app update
 * whenever active launch-blocking rules and Usage Access permission are configured.
 */
class AppBlockerBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED || action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            AppBlockerEngine.syncMonitorService(context.applicationContext)
        }
    }
}
