package com.safeshield.safeshield

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.view.WindowCompat
import com.safeshield.safeshield.blocker.AppBlockerEngine
import com.safeshield.safeshield.data.BlocklistUpdater
import com.safeshield.safeshield.data.NativeDatabase
import com.safeshield.safeshield.security.SecurityManager
import com.safeshield.safeshield.update.AppUpdateManager
import com.safeshield.safeshield.vpn.SafeShieldVpnService
import com.safeshield.safeshield.vpn.VpnState
import com.safeshield.safeshield.vpn.VpnStateBus
import com.safeshield.safeshield.worker.AppUpdateCheckWorker
import com.safeshield.safeshield.worker.BlocklistUpdateWorker
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedReader
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.util.concurrent.Executors

/**
 * Main Android activity hosting the Flutter UI and bridging native VPN, Keystore/Biometric
 * security, WorkManager blocklist updates, and Storage Access Framework file import/export.
 */
class MainActivity : FlutterFragmentActivity() {

    private lateinit var nativeDb: NativeDatabase
    private lateinit var securityManager: SecurityManager
    private lateinit var appUpdateManager: AppUpdateManager
    private val bgExecutor = Executors.newSingleThreadExecutor()

    private var methodChannel: MethodChannel? = null
    private var pendingVpnResult: MethodChannel.Result? = null
    private var pendingExportResult: MethodChannel.Result? = null
    private var pendingExportContent: String? = null
    private var pendingImportResult: MethodChannel.Result? = null
    private var pendingBlockedPayload: Map<String, String>? = null
    private var pendingOpenRoute: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        nativeDb = NativeDatabase(applicationContext)
        securityManager = SecurityManager(applicationContext)
        appUpdateManager = AppUpdateManager(applicationContext)
        BlocklistUpdateWorker.schedulePeriodic(applicationContext)
        AppUpdateCheckWorker.schedulePeriodic(
            applicationContext,
            enabled = appUpdateManager.isAutoCheckEnabled()
        )
        captureDeepLink(intent)
    }

    override fun onResume() {
        super.onResume()
        bgExecutor.execute {
            runCatching { AppBlockerEngine.syncMonitorService(applicationContext) }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureDeepLink(intent)
        pendingBlockedPayload?.let { payload ->
            methodChannel?.invokeMethod("onBlockedSiteOpened", payload)
            pendingBlockedPayload = null
        }
        pendingOpenRoute?.let { route ->
            methodChannel?.invokeMethod("onOpenRouteRequested", route)
            pendingOpenRoute = null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            handleMethodCall(call, result)
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                private var listener: VpnStateBus.Listener? = null

                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    if (events == null) return
                    val l = object : VpnStateBus.Listener {
                        override fun onEvent(payload: Map<String, Any?>) {
                            runOnUiThread { events.success(payload) }
                        }
                    }
                    listener = l
                    VpnStateBus.addListener(l)
                }

                override fun onCancel(arguments: Any?) {
                    listener?.let { VpnStateBus.removeListener(it) }
                    listener = null
                }
            })
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getVpnState" -> {
                val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
                val net = SafeShieldVpnService.inspectCurrentNetwork(this, cm)
                VpnStateBus.updateState {
                    it.copy(
                        networkType = net.networkType,
                        privateDnsActive = net.privateDnsActive,
                        privateDnsHost = net.privateDnsHost,
                        todayBlockedCount = nativeDb.getTodayBlockedTotal()
                    )
                }
                result.success(VpnStateBus.currentState().toMap())
            }

            "prepareAndStartVpn" -> {
                val prepareIntent = VpnService.prepare(this)
                if (prepareIntent != null) {
                    pendingVpnResult = result
                    VpnStateBus.updateState { it.copy(state = VpnState.PERMISSION_REQUIRED) }
                    @Suppress("DEPRECATION")
                    startActivityForResult(prepareIntent, REQ_VPN_PERMISSION)
                } else {
                    startVpnService()
                    result.success(true)
                }
            }

            "stopVpn" -> {
                val stopIntent = Intent(this, SafeShieldVpnService::class.java).apply {
                    action = SafeShieldVpnService.ACTION_STOP
                }
                startService(stopIntent)
                result.success(true)
            }

            "reloadRules" -> {
                @Suppress("UNCHECKED_CAST")
                val config = call.arguments as? Map<String, Any?> ?: emptyMap()
                bgExecutor.execute {
                    nativeDb.saveRuntimeConfig(config)
                    AppBlockerEngine.saveAndSyncConfig(applicationContext, config)
                    val state = VpnStateBus.currentState().state
                    if (state == VpnState.PROTECTED || state == VpnState.RECONNECTING) {
                        val intent = Intent(this, SafeShieldVpnService::class.java).apply {
                            action = SafeShieldVpnService.ACTION_RELOAD_RULES
                        }
                        runCatching { startService(intent) }
                    }
                    runOnUiThread { result.success(true) }
                }
            }

            "updateBlocklistsNow" -> {
                @Suppress("UNCHECKED_CAST")
                val args = call.arguments as? Map<String, Any?>
                val sourceIds = (args?.get("sourceIds") as? List<*>)?.mapNotNull { it?.toString() }?.toSet()
                bgExecutor.execute {
                    val updater = BlocklistUpdater(applicationContext, nativeDb)
                    val update = updater.updateAll(sourceIds)
                    val state = VpnStateBus.currentState().state
                    if (state == VpnState.PROTECTED || state == VpnState.RECONNECTING) {
                        val intent = Intent(this, SafeShieldVpnService::class.java).apply {
                            action = SafeShieldVpnService.ACTION_RELOAD_RULES
                        }
                        runCatching { startService(intent) }
                    }
                    runOnUiThread {
                        result.success(
                            mapOf(
                                "success" to update.success,
                                "totalDomains" to update.totalDomains,
                                "updatedSources" to update.updatedSources,
                                "failedSources" to update.failedSources,
                                "message" to update.message
                            )
                        )
                    }
                }
            }

            "getBlocklistMeta" -> {
                bgExecutor.execute {
                    nativeDb.readActiveBlocklistMap()
                    val summary = nativeDb.getBlocklistMetaSummary()
                    runOnUiThread { result.success(summary) }
                }
            }

            "getAnalyticsSnapshot" -> {
                val days = (call.argument<Number>("days")?.toInt() ?: 30).coerceIn(1, 365)
                bgExecutor.execute {
                    val snapshot = nativeDb.getAnalyticsSnapshot(days)
                    runOnUiThread { result.success(snapshot) }
                }
            }

            "pruneActivityOlderThan" -> {
                val days = call.argument<Number>("days")?.toInt() ?: 30
                bgExecutor.execute {
                    nativeDb.pruneOlderThan(days)
                    runOnUiThread { result.success(true) }
                }
            }

            "clearActivityHistory" -> {
                bgExecutor.execute {
                    nativeDb.clearAllHistory()
                    VpnStateBus.updateState { it.copy(todayBlockedCount = 0L) }
                    runOnUiThread { result.success(true) }
                }
            }

            "openVpnSettings" -> {
                val intent = Intent(Settings.ACTION_VPN_SETTINGS).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                runCatching { startActivity(intent) }
                result.success(true)
            }

            "openPrivateDnsSettings" -> {
                val intent = Intent(Settings.ACTION_WIRELESS_SETTINGS).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                runCatching { startActivity(intent) }
                result.success(true)
            }

            "requestNotificationPermission" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                    ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) !=
                    PackageManager.PERMISSION_GRANTED
                ) {
                    ActivityCompat.requestPermissions(
                        this,
                        arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                        REQ_NOTIFICATIONS
                    )
                    result.success(false)
                } else {
                    result.success(true)
                }
            }

            "hasPin" -> result.success(securityManager.hasPin())

            "setPin" -> {
                val pin = call.argument<String>("pin") ?: ""
                val hint = call.argument<String>("trustedContactHint")
                result.success(securityManager.setPin(pin, hint))
            }

            "verifyPin" -> {
                val pin = call.argument<String>("pin") ?: ""
                result.success(securityManager.verifyPin(pin))
            }

            "clearPin" -> {
                val pin = call.argument<String>("pin") ?: ""
                result.success(securityManager.clearPin(pin))
            }

            "forceClearPinForRecovery" -> {
                securityManager.forceClearPinForRecovery()
                result.success(true)
            }

            "getTrustedContactHint" -> result.success(securityManager.getTrustedContactHint())

            "canUseBiometrics" -> result.success(securityManager.canUseBiometrics())

            "authenticateBiometrics" -> {
                val title = call.argument<String>("title") ?: "Unlock SafeShield Settings"
                val subtitle = call.argument<String>("subtitle") ?: "Authenticate to change Strict Mode protection"
                securityManager.authenticateBiometrics(
                    activity = this,
                    title = title,
                    subtitle = subtitle,
                    negativeButtonText = "Use PIN"
                ) { ok, err ->
                    result.success(mapOf("authenticated" to ok, "error" to err))
                }
            }

            "exportTextFile" -> {
                val filename = call.argument<String>("filename") ?: "safeshield_export.json"
                val content = call.argument<String>("content") ?: ""
                pendingExportResult = result
                pendingExportContent = content
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = if (filename.endsWith(".json")) "application/json" else "text/plain"
                    putExtra(Intent.EXTRA_TITLE, filename)
                }
                @Suppress("DEPRECATION")
                startActivityForResult(intent, REQ_EXPORT_FILE)
            }

            "importTextFile" -> {
                pendingImportResult = result
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "*/*"
                }
                @Suppress("DEPRECATION")
                startActivityForResult(intent, REQ_IMPORT_FILE)
            }

            "consumePendingBlockedSite" -> {
                result.success(pendingBlockedPayload)
                pendingBlockedPayload = null
            }

            "getAppInfo" -> {
                val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    packageManager.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0))
                } else {
                    @Suppress("DEPRECATION")
                    packageManager.getPackageInfo(packageName, 0)
                }
                val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    pkgInfo.longVersionCode
                } else {
                    @Suppress("DEPRECATION")
                    pkgInfo.versionCode.toLong()
                }
                result.success(
                    mapOf(
                        "versionName" to (pkgInfo.versionName ?: "1.0.0"),
                        "versionCode" to versionCode,
                        "sdkInt" to Build.VERSION.SDK_INT,
                        "androidRelease" to Build.VERSION.RELEASE,
                        "deviceModel" to "${Build.MANUFACTURER} ${Build.MODEL}"
                    )
                )
            }

            "scheduleBlocklistUpdates" -> {
                val wifiOnly = call.argument<Boolean>("wifiOnly") ?: false
                BlocklistUpdateWorker.schedulePeriodic(applicationContext, wifiOnly = wifiOnly)
                result.success(true)
            }

            "consumePendingOpenRoute" -> {
                result.success(pendingOpenRoute)
                pendingOpenRoute = null
            }

            "getUpdateInstallSource" -> {
                val info = appUpdateManager.getInstallSource().toMutableMap()
                info["savedManifestUrl"] = appUpdateManager.getSavedManifestUrl()
                info["autoCheckEnabled"] = appUpdateManager.isAutoCheckEnabled()
                info["lastCheckedMs"] = appUpdateManager.getLastCheckedMs()
                info["canRequestPackageInstalls"] = appUpdateManager.canRequestPackageInstalls()
                result.success(info)
            }

            "saveAppUpdateConfig" -> {
                val manifestUrl = call.argument<String>("manifestUrl") ?: ""
                val autoCheck = call.argument<Boolean>("autoCheck") ?: true
                appUpdateManager.saveUpdateConfig(manifestUrl, autoCheck)
                AppUpdateCheckWorker.schedulePeriodic(applicationContext, enabled = autoCheck)
                result.success(true)
            }

            "checkForAppUpdate" -> {
                val manifestUrl = call.argument<String>("manifestUrl")
                    ?: appUpdateManager.getSavedManifestUrl()
                bgExecutor.execute {
                    val res = appUpdateManager.checkForUpdate(manifestUrl)
                    val manifest = res.manifest
                    runOnUiThread {
                        result.success(
                            mapOf(
                                "success" to res.success,
                                "updateAvailable" to res.updateAvailable,
                                "currentVersionCode" to res.currentVersionCode,
                                "currentVersionName" to res.currentVersionName,
                                "errorMessage" to res.errorMessage,
                                "manifest" to manifest?.let {
                                    mapOf(
                                        "latestVersionCode" to it.latestVersionCode,
                                        "latestVersionName" to it.latestVersionName,
                                        "apkUrl" to it.apkUrl,
                                        "sha256" to it.sha256,
                                        "selectedAbi" to it.selectedAbi,
                                        "releaseNotes" to it.releaseNotes,
                                        "mandatory" to it.mandatory,
                                        "publishedAt" to it.publishedAt
                                    )
                                }
                            )
                        )
                    }
                }
            }

            "downloadAndInstallUpdate" -> {
                val apkUrl = call.argument<String>("apkUrl") ?: ""
                val sha256 = call.argument<String>("sha256") ?: ""
                bgExecutor.execute {
                    val res = appUpdateManager.downloadVerifyAndInstall(apkUrl, sha256) { pct ->
                        VpnStateBus.emitUpdateProgress(pct)
                    }
                    runOnUiThread {
                        result.success(
                            mapOf(
                                "success" to res.success,
                                "needsInstallPermission" to res.needsInstallPermission,
                                "installerLaunched" to res.installerLaunched,
                                "message" to res.message
                            )
                        )
                    }
                }
            }

            "launchPendingUpdateInstaller" -> {
                result.success(appUpdateManager.launchPendingDownloadedInstaller())
            }

            "canRequestPackageInstalls" -> {
                result.success(appUpdateManager.canRequestPackageInstalls())
            }

            "openInstallPermissionSettings" -> {
                appUpdateManager.openInstallPermissionSettings()
                result.success(true)
            }

            "openExternalUrl" -> {
                val url = call.argument<String>("url") ?: ""
                if (url.startsWith("https://") || url.startsWith("market://")) {
                    appUpdateManager.openUrlExternally(url)
                }
                result.success(true)
            }

            "getInstalledApps" -> {
                bgExecutor.execute {
                    val apps = AppBlockerEngine.getInstalledLaunchableApps(applicationContext)
                    runOnUiThread { result.success(apps) }
                }
            }

            "getAppBlockerPermissions" -> {
                val hasUsage = AppBlockerEngine.hasUsageAccess(applicationContext)
                val hasOverlay = AppBlockerEngine.hasOverlayPermission(applicationContext)
                val activeCount = AppBlockerEngine.activeLaunchBlockedRules(applicationContext).size
                result.success(
                    mapOf(
                        "hasUsageAccess" to hasUsage,
                        "hasOverlayPermission" to hasOverlay,
                        "launchMonitorActive" to (hasUsage && activeCount > 0)
                    )
                )
            }

            "openUsageAccessSettings" -> {
                AppBlockerEngine.openUsageAccessSettings(this)
                result.success(true)
            }

            "openOverlayPermissionSettings" -> {
                AppBlockerEngine.openOverlayPermissionSettings(this)
                result.success(true)
            }

            else -> result.notImplemented()
        }
    }

    private fun startVpnService() {
        val intent = Intent(this, SafeShieldVpnService::class.java).apply {
            action = SafeShieldVpnService.ACTION_START
        }
        ContextCompat.startForegroundService(this, intent)
    }

    private fun captureDeepLink(intent: Intent?) {
        val domain = intent?.getStringExtra(EXTRA_BLOCKED_DOMAIN)
        val category = intent?.getStringExtra(EXTRA_BLOCKED_CATEGORY)
        if (!domain.isNullOrBlank()) {
            pendingBlockedPayload = mapOf(
                "domain" to domain,
                "categoryId" to (category ?: "unknown")
            )
        }
        val route = intent?.getStringExtra(EXTRA_OPEN_ROUTE)
        if (!route.isNullOrBlank()) {
            pendingOpenRoute = route
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        when (requestCode) {
            REQ_VPN_PERMISSION -> {
                val res = pendingVpnResult
                pendingVpnResult = null
                if (resultCode == Activity.RESULT_OK) {
                    startVpnService()
                    res?.success(true)
                } else {
                    VpnStateBus.updateState {
                        it.copy(
                            state = VpnState.PERMISSION_REQUIRED,
                            errorCode = "permission_denied",
                            errorMessage = "VPN permission was denied by the user."
                        )
                    }
                    res?.success(false)
                }
            }

            REQ_EXPORT_FILE -> {
                val res = pendingExportResult
                val content = pendingExportContent
                pendingExportResult = null
                pendingExportContent = null
                val uri = data?.data
                if (resultCode == Activity.RESULT_OK && uri != null && content != null) {
                    bgExecutor.execute {
                        val ok = runCatching {
                            contentResolver.openOutputStream(uri)?.use { stream ->
                                OutputStreamWriter(stream).use { it.write(content) }
                            }
                            true
                        }.getOrDefault(false)
                        runOnUiThread { res?.success(ok) }
                    }
                } else {
                    res?.success(false)
                }
            }

            REQ_IMPORT_FILE -> {
                val res = pendingImportResult
                pendingImportResult = null
                val uri = data?.data
                if (resultCode == Activity.RESULT_OK && uri != null) {
                    bgExecutor.execute {
                        val text = runCatching {
                            contentResolver.openInputStream(uri)?.use { stream ->
                                BufferedReader(InputStreamReader(stream)).readText()
                            }
                        }.getOrNull()
                        runOnUiThread { res?.success(text) }
                    }
                } else {
                    res?.success(null)
                }
            }
        }
    }

    override fun onDestroy() {
        bgExecutor.shutdownNow()
        super.onDestroy()
    }

    companion object {
        private const val METHOD_CHANNEL = "com.safeshield.safeshield/vpn"
        private const val EVENT_CHANNEL = "com.safeshield.safeshield/events"
        private const val REQ_VPN_PERMISSION = 4001
        private const val REQ_NOTIFICATIONS = 4002
        private const val REQ_EXPORT_FILE = 4003
        private const val REQ_IMPORT_FILE = 4004

        const val EXTRA_BLOCKED_DOMAIN = "extra_blocked_domain"
        const val EXTRA_BLOCKED_CATEGORY = "extra_blocked_category"
        const val EXTRA_OPEN_ROUTE = "extra_open_route"
    }
}
