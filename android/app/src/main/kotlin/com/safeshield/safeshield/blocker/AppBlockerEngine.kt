package com.safeshield.safeshield.blocker

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import com.safeshield.safeshield.data.NativeDatabase
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.ConcurrentHashMap

data class NativeAppBlockRule(
    val packageName: String,
    val appName: String,
    val scope: String,
    val blockLaunch: Boolean,
    val blockNetwork: Boolean,
    val enabled: Boolean
)

/**
 * Thread-safe native App Blocker engine:
 *  - Discovers user-launchable installed apps cleanly via PackageManager launcher intents
 *  - Checks Usage Access (PACKAGE_USAGE_STATS) & Display Over Other Apps (SYSTEM_ALERT_WINDOW)
 *  - Detects blocked foreground apps in real time via UsageEvents (+ recent UsageStats fallback)
 *  - Launches SafeShield's instant native AppBlockedActivity lock screen
 */
object AppBlockerEngine {

    private const val PREFS_NAME = "safeshield_app_blocker_prefs"
    private const val KEY_RULES_JSON = "rules_json"
    private const val KEY_FOCUS_ACTIVE = "focus_active"
    private const val KEY_FOCUS_MODE_NAME = "focus_mode_name"
    private const val KEY_FOCUS_EXPIRES_AT_MS = "focus_expires_at_ms"

    private val ALWAYS_PROTECTED_PACKAGES = setOf(
        "com.android.settings",
        "com.android.systemui",
        "com.android.packageinstaller",
        "com.google.android.packageinstaller",
        "com.android.permissioncontroller",
        "com.google.android.permissioncontroller"
    )

    private val lockCooldownMap = ConcurrentHashMap<String, Long>()
    private val statThrottleMap = ConcurrentHashMap<String, Long>()

    @Volatile
    private var lastObservedForegroundPackage: String? = null

    fun hasUsageAccess(context: Context): Boolean {
        return try {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            }
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            false
        }
    }

    fun hasOverlayPermission(context: Context): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)
    }

    fun openUsageAccessSettings(context: Context) {
        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        runCatching { context.startActivity(intent) }
    }

    fun openOverlayPermissionSettings(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:${context.packageName}")
            ).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            }
            runCatching { context.startActivity(intent) }
        }
    }

    fun getInstalledLaunchableApps(context: Context): List<Map<String, Any>> {
        val pm = context.packageManager
        val launcherIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolveInfos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(launcherIntent, PackageManager.ResolveInfoFlags.of(0L))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(launcherIntent, 0)
        }

        val excluded = excludedPackages(context)
        val seen = HashMap<String, Map<String, Any>>()

        for (ri in resolveInfos) {
            val act = ri.activityInfo ?: continue
            val pkg = act.packageName ?: continue
            if (pkg.isBlank() || excluded.contains(pkg) || seen.containsKey(pkg)) continue

            val appInfo = act.applicationInfo
            val label = runCatching { ri.loadLabel(pm)?.toString() }.getOrNull()
                ?.trim()
                ?.takeIf { it.isNotEmpty() }
                ?: runCatching { pm.getApplicationLabel(appInfo).toString() }.getOrNull()
                ?: pkg

            val isSystem = (appInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0 &&
                (appInfo.flags and ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) == 0

            seen[pkg] = mapOf(
                "packageName" to pkg,
                "appName" to label,
                "isSystemApp" to isSystem
            )
        }

        return seen.values.sortedBy { (it["appName"] as String).lowercase() }
    }

    fun saveAndSyncConfig(context: Context, config: Map<String, Any?>) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val rawList = config["appBlockRules"] as? List<*> ?: emptyList<Any?>()
        val arr = JSONArray()
        for (item in rawList) {
            val map = item as? Map<*, *> ?: continue
            val pkg = map["packageName"]?.toString()?.trim().orEmpty()
            if (pkg.isEmpty()) continue
            arr.put(
                JSONObject().apply {
                    put("packageName", pkg)
                    put("appName", map["appName"]?.toString() ?: pkg)
                    put("scope", map["scope"]?.toString() ?: "always")
                    put("blockLaunch", (map["blockLaunch"] as? Boolean) ?: true)
                    put("blockNetwork", (map["blockNetwork"] as? Boolean) ?: true)
                    put("enabled", (map["enabled"] as? Boolean) ?: true)
                }
            )
        }

        val focusActive = (config["focusActive"] as? Boolean) ?: false
        val focusModeName = config["focusModeName"]?.toString() ?: ""
        val focusExpiresAtMs = (config["focusExpiresAtMs"] as? Number)?.toLong() ?: 0L

        prefs.edit()
            .putString(KEY_RULES_JSON, arr.toString())
            .putBoolean(KEY_FOCUS_ACTIVE, focusActive)
            .putString(KEY_FOCUS_MODE_NAME, focusModeName)
            .putLong(KEY_FOCUS_EXPIRES_AT_MS, focusExpiresAtMs)
            .apply()

        syncMonitorService(context)
    }

    fun loadSavedRules(context: Context): List<NativeAppBlockRule> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val json = prefs.getString(KEY_RULES_JSON, null) ?: return emptyList()
        return runCatching {
            val arr = JSONArray(json)
            val list = ArrayList<NativeAppBlockRule>(arr.length())
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val pkg = obj.optString("packageName", "")
                if (pkg.isBlank()) continue
                list.add(
                    NativeAppBlockRule(
                        packageName = pkg,
                        appName = obj.optString("appName", pkg),
                        scope = obj.optString("scope", "always"),
                        blockLaunch = obj.optBoolean("blockLaunch", true),
                        blockNetwork = obj.optBoolean("blockNetwork", true),
                        enabled = obj.optBoolean("enabled", true)
                    )
                )
            }
            list
        }.getOrDefault(emptyList())
    }

    fun isFocusEffectivelyActive(context: Context, nowMs: Long = System.currentTimeMillis()): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val active = prefs.getBoolean(KEY_FOCUS_ACTIVE, false)
        if (!active) return false
        val expiresAt = prefs.getLong(KEY_FOCUS_EXPIRES_AT_MS, 0L)
        return expiresAt <= 0L || nowMs < expiresAt
    }

    fun activeLaunchBlockedRules(context: Context, nowMs: Long = System.currentTimeMillis()): List<NativeAppBlockRule> {
        val rules = loadSavedRules(context)
        val focusActive = isFocusEffectivelyActive(context, nowMs)
        val excluded = excludedPackages(context)
        return rules.filter { isRuleActiveForLaunch(it, focusActive, excluded) }
    }

    fun syncMonitorService(context: Context) {
        val activeLaunch = activeLaunchBlockedRules(context)
        if (activeLaunch.isNotEmpty() && hasUsageAccess(context)) {
            AppBlockerService.startOrUpdate(context, activeLaunch.size)
            evaluateForegroundApp(context)
        } else {
            AppBlockerService.stop(context)
        }
    }

    fun evaluateForegroundApp(context: Context, nativeDb: NativeDatabase? = null) {
        if (!hasUsageAccess(context)) return
        val rules = loadSavedRules(context)
        if (rules.isEmpty()) return

        val now = System.currentTimeMillis()
        val focusActive = isFocusEffectivelyActive(context, now)
        val excluded = excludedPackages(context)
        val foregroundPkg = detectForegroundPackage(context, now) ?: return
        if (excluded.contains(foregroundPkg)) return

        val matchedRule = resolveBlockedRule(
            packageName = foregroundPkg,
            rules = rules,
            focusActive = focusActive,
            excludedPackages = excluded
        ) ?: return

        val lastLockedAt = lockCooldownMap[foregroundPkg] ?: 0L
        if (now - lastLockedAt < 1200L) return
        lockCooldownMap[foregroundPkg] = now

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val focusModeName = prefs.getString(KEY_FOCUS_MODE_NAME, "") ?: ""
        val reason = if (matchedRule.scope == "focus_only") {
            if (focusModeName.isNotBlank()) "Focus Mode ($focusModeName)" else "Focus Mode Active"
        } else {
            "App Blocker Active"
        }

        // Record blocked attempt in aggregate analytics (throttled every 15s per package)
        val lastStat = statThrottleMap[foregroundPkg] ?: 0L
        if (now - lastStat >= 15_000L) {
            statThrottleMap[foregroundPkg] = now
            val db = nativeDb ?: runCatching { NativeDatabase(context.applicationContext) }.getOrNull()
            db?.recordBlockedEvent(
                domain = matchedRule.packageName,
                categoryId = if (matchedRule.scope == "focus_only") "focus_distractions" else "app_blocker",
                reason = reason,
                detailedLoggingEnabled = db.isDetailedLoggingEnabled()
            )
        }

        val lockIntent = Intent(context, AppBlockedActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
            putExtra(AppBlockedActivity.EXTRA_PACKAGE_NAME, matchedRule.packageName)
            putExtra(AppBlockedActivity.EXTRA_APP_NAME, matchedRule.appName)
            putExtra(AppBlockedActivity.EXTRA_REASON, reason)
        }
        runCatching { context.startActivity(lockIntent) }
    }

    private fun detectForegroundPackage(context: Context, nowMs: Long): String? {
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return null

        var latestPkg: String? = null
        var latestTs = 0L

        val events = runCatching { usm.queryEvents(nowMs - 4_000L, nowMs) }.getOrNull()
        if (events != null) {
            val event = UsageEvents.Event()
            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                val isForegroundEvent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    event.eventType == UsageEvents.Event.ACTIVITY_RESUMED ||
                        @Suppress("DEPRECATION")
                        event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND
                } else {
                    @Suppress("DEPRECATION")
                    event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND
                }
                if (isForegroundEvent && event.timeStamp >= latestTs && !event.packageName.isNullOrBlank()) {
                    latestTs = event.timeStamp
                    latestPkg = event.packageName
                }
            }
        }

        if (latestPkg != null) {
            lastObservedForegroundPackage = latestPkg
            return latestPkg
        }

        // Fallback when monitoring starts while target app is already open on screen
        val cached = lastObservedForegroundPackage
        if (cached != null) return cached

        val stats = runCatching {
            usm.queryUsageStats(UsageStatsManager.INTERVAL_BEST, nowMs - 10_000L, nowMs)
        }.getOrNull()
        val recent = stats
            ?.filter { it.packageName != context.packageName && it.lastTimeUsed >= nowMs - 5_000L }
            ?.maxByOrNull { it.lastTimeUsed }
            ?.packageName

        if (recent != null) {
            lastObservedForegroundPackage = recent
        }
        return recent
    }

    private fun excludedPackages(context: Context): Set<String> {
        val set = HashSet<String>(ALWAYS_PROTECTED_PACKAGES)
        set.add(context.packageName)
        val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val homeResolve = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.packageManager.resolveActivity(homeIntent, PackageManager.ResolveInfoFlags.of(0L))
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.resolveActivity(homeIntent, 0)
        }
        homeResolve?.activityInfo?.packageName?.let { set.add(it) }
        return set
    }

    fun isRuleActiveForLaunch(
        rule: NativeAppBlockRule,
        focusActive: Boolean,
        excludedPackages: Set<String>
    ): Boolean {
        if (!rule.enabled || !rule.blockLaunch) return false
        if (excludedPackages.contains(rule.packageName)) return false
        return rule.scope == "always" || (rule.scope == "focus_only" && focusActive)
    }

    fun resolveBlockedRule(
        packageName: String,
        rules: List<NativeAppBlockRule>,
        focusActive: Boolean,
        excludedPackages: Set<String>
    ): NativeAppBlockRule? {
        if (excludedPackages.contains(packageName)) return null
        return rules.firstOrNull { rule ->
            rule.packageName == packageName &&
                isRuleActiveForLaunch(rule, focusActive, excludedPackages)
        }
    }
}
