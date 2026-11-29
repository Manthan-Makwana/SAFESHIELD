package com.safeshield.safeshield.worker

import android.content.Context
import android.content.Intent
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.safeshield.safeshield.data.BlocklistUpdater
import com.safeshield.safeshield.data.NativeDatabase
import com.safeshield.safeshield.vpn.SafeShieldVpnService
import com.safeshield.safeshield.vpn.VpnState
import com.safeshield.safeshield.vpn.VpnStateBus
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.util.concurrent.TimeUnit

/**
 * WorkManager background worker that refreshes local domain blocklists on a schedule
 * or manual request, validates integrity, and notifies the active VPN service to reload rules.
 */
class BlocklistUpdateWorker(
    appContext: Context,
    params: WorkerParameters
) : CoroutineWorker(appContext, params) {

    override suspend fun doWork(): Result = withContext(Dispatchers.IO) {
        val db = NativeDatabase(applicationContext)
        val updater = BlocklistUpdater(applicationContext, db)
        val enabled = inputData.getStringArray(KEY_SOURCE_IDS)?.toSet()
        val updateResult = updater.updateAll(enabled)

        // Reload rules seamlessly if VPN is currently active
        val currentState = VpnStateBus.currentState().state
        if (currentState == VpnState.PROTECTED || currentState == VpnState.RECONNECTING) {
            val reloadIntent = Intent(applicationContext, SafeShieldVpnService::class.java).apply {
                action = SafeShieldVpnService.ACTION_RELOAD_RULES
            }
            runCatching { applicationContext.startService(reloadIntent) }
        }

        if (updateResult.success) Result.success() else Result.retry()
    }

    companion object {
        private const val PERIODIC_WORK_NAME = "safeshield_periodic_blocklist_update"
        private const val IMMEDIATE_WORK_NAME = "safeshield_immediate_blocklist_update"
        const val KEY_SOURCE_IDS = "source_ids"

        fun schedulePeriodic(context: Context, wifiOnly: Boolean = false) {
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(if (wifiOnly) NetworkType.UNMETERED else NetworkType.CONNECTED)
                .setRequiresBatteryNotLow(true)
                .build()

            val request = PeriodicWorkRequestBuilder<BlocklistUpdateWorker>(24, TimeUnit.HOURS)
                .setConstraints(constraints)
                .build()

            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                PERIODIC_WORK_NAME,
                ExistingPeriodicWorkPolicy.UPDATE,
                request
            )
        }

        fun triggerImmediate(context: Context) {
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()

            val request = OneTimeWorkRequestBuilder<BlocklistUpdateWorker>()
                .setConstraints(constraints)
                .build()

            WorkManager.getInstance(context).enqueueUniqueWork(
                IMMEDIATE_WORK_NAME,
                ExistingWorkPolicy.REPLACE,
                request
            )
        }
    }
}
