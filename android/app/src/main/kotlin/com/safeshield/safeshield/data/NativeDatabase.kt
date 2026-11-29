package com.safeshield.safeshield.data

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import com.safeshield.safeshield.filter.CompactDomainIndex
import com.safeshield.safeshield.filter.CustomRuleEntry
import com.safeshield.safeshield.filter.DomainNormalizer
import com.safeshield.safeshield.filter.FocusRuleConfig
import com.safeshield.safeshield.filter.RuleSnapshot
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.BufferedReader
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.InputStreamReader
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.zip.CRC32
import java.util.zip.GZIPInputStream
import java.util.zip.GZIPOutputStream

data class BlockedEventRecord(
    val id: Long,
    val timestampMs: Long,
    val domain: String,
    val categoryId: String,
    val reason: String
)

data class BlocklistSourceMeta(
    val sourceId: String,
    val categoryId: String,
    val url: String,
    val license: String,
    val lastUpdatedMs: Long,
    val domainCount: Int,
    val status: String,
    val errorMessage: String?
)

/**
 * Thread-safe native SQLite + compressed binary blocklist store.
 *
 * Ensures:
 *  - Real blocked request counts & protection sessions are recorded on disk even when the
 *    Flutter Activity is closed.
 *  - Detailed domain logs are ONLY persisted when `detailedLoggingEnabled` is explicitly turned on.
 *  - Blocklist snapshots are stored gzipped with CRC32 integrity verification and atomic
 *    swap + rollback (`active_blocklist.bin.gz` / `backup_blocklist.bin.gz`).
 */
class NativeDatabase(private val context: Context) :
    SQLiteOpenHelper(context, DB_NAME, null, DB_VERSION) {

    private val prefs = context.getSharedPreferences(CONFIG_PREFS, Context.MODE_PRIVATE)
    private val blocklistDir = File(context.filesDir, "blocklists").apply { mkdirs() }
    private val activeSnapshotFile = File(blocklistDir, "active_blocklist.bin.gz")
    private val backupSnapshotFile = File(blocklistDir, "backup_blocklist.bin.gz")

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS daily_category_stats (
                date_key TEXT NOT NULL,
                category_id TEXT NOT NULL,
                blocked_count INTEGER NOT NULL DEFAULT 0,
                PRIMARY KEY (date_key, category_id)
            )
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS blocked_events (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                timestamp_ms INTEGER NOT NULL,
                domain TEXT NOT NULL,
                category_id TEXT NOT NULL,
                reason TEXT NOT NULL
            )
            """.trimIndent()
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_blocked_events_ts ON blocked_events(timestamp_ms DESC)")
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS vpn_sessions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                started_at_ms INTEGER NOT NULL,
                ended_at_ms INTEGER NOT NULL,
                duration_seconds INTEGER NOT NULL,
                network_type TEXT NOT NULL
            )
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS blocklist_meta (
                source_id TEXT PRIMARY KEY,
                category_id TEXT NOT NULL,
                url TEXT NOT NULL,
                license TEXT NOT NULL,
                last_updated_ms INTEGER NOT NULL DEFAULT 0,
                domain_count INTEGER NOT NULL DEFAULT 0,
                status TEXT NOT NULL DEFAULT 'ready',
                error_message TEXT
            )
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS custom_rules_mirror (
                domain TEXT PRIMARY KEY,
                is_allow INTEGER NOT NULL,
                include_subdomains INTEGER NOT NULL DEFAULT 1,
                expires_at_ms INTEGER
            )
            """.trimIndent()
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        // Safe additive migrations
        onCreate(db)
    }

    @Synchronized
    fun recordBlockedEvent(
        domain: String,
        categoryId: String,
        reason: String,
        detailedLoggingEnabled: Boolean,
        nowMs: Long = System.currentTimeMillis()
    ) {
        val db = writableDatabase
        val dateKey = formatDateKey(nowMs)
        db.beginTransaction()
        try {
            db.execSQL(
                """
                INSERT INTO daily_category_stats(date_key, category_id, blocked_count)
                VALUES (?, ?, 1)
                ON CONFLICT(date_key, category_id)
                DO UPDATE SET blocked_count = blocked_count + 1
                """.trimIndent(),
                arrayOf(dateKey, categoryId)
            )
            if (detailedLoggingEnabled) {
                val values = ContentValues().apply {
                    put("timestamp_ms", nowMs)
                    put("domain", domain)
                    put("category_id", categoryId)
                    put("reason", reason)
                }
                db.insert("blocked_events", null, values)
                // Keep detailed logs bounded to last 2,500 events
                db.execSQL(
                    """
                    DELETE FROM blocked_events
                    WHERE id NOT IN (
                        SELECT id FROM blocked_events ORDER BY timestamp_ms DESC LIMIT 2500
                    )
                    """.trimIndent()
                )
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    @Synchronized
    fun recordVpnSession(
        startedAtMs: Long,
        endedAtMs: Long,
        networkType: String
    ) {
        val durationSec = ((endedAtMs - startedAtMs) / 1000L).coerceAtLeast(0L)
        if (durationSec <= 0L) return
        val values = ContentValues().apply {
            put("started_at_ms", startedAtMs)
            put("ended_at_ms", endedAtMs)
            put("duration_seconds", durationSec)
            put("network_type", networkType)
        }
        writableDatabase.insert("vpn_sessions", null, values)
    }

    @Synchronized
    fun getTodayBlockedTotal(nowMs: Long = System.currentTimeMillis()): Long {
        val dateKey = formatDateKey(nowMs)
        readableDatabase.rawQuery(
            "SELECT COALESCE(SUM(blocked_count), 0) FROM daily_category_stats WHERE date_key = ?",
            arrayOf(dateKey)
        ).use { cursor ->
            return if (cursor.moveToFirst()) cursor.getLong(0) else 0L
        }
    }

    @Synchronized
    fun getAnalyticsSnapshot(days: Int = 30, nowMs: Long = System.currentTimeMillis()): Map<String, Any?> {
        val db = readableDatabase
        val todayKey = formatDateKey(nowMs)
        val weekStartKey = formatDateKey(nowMs - 6L * 86_400_000L)
        val monthStartKey = formatDateKey(nowMs - (days - 1L) * 86_400_000L)

        var todayTotal = 0L
        var weekTotal = 0L
        var monthTotal = 0L

        db.rawQuery(
            """
            SELECT date_key, SUM(blocked_count) as total
            FROM daily_category_stats
            WHERE date_key >= ?
            GROUP BY date_key
            ORDER BY date_key ASC
            """.trimIndent(),
            arrayOf(monthStartKey)
        ).use { cursor ->
            val dailyList = ArrayList<Map<String, Any>>()
            while (cursor.moveToNext()) {
                val dk = cursor.getString(0)
                val cnt = cursor.getLong(1)
                dailyList.add(mapOf("date" to dk, "count" to cnt))
                if (dk == todayKey) todayTotal += cnt
                if (dk >= weekStartKey) weekTotal += cnt
                monthTotal += cnt
            }

            val categoryMap = HashMap<String, Long>()
            db.rawQuery(
                """
                SELECT category_id, SUM(blocked_count)
                FROM daily_category_stats
                WHERE date_key >= ?
                GROUP BY category_id
                """.trimIndent(),
                arrayOf(monthStartKey)
            ).use { catCursor ->
                while (catCursor.moveToNext()) {
                    categoryMap[catCursor.getString(0)] = catCursor.getLong(1)
                }
            }

            var totalDurationSec = 0L
            val sessions = ArrayList<Map<String, Any>>()
            db.rawQuery(
                """
                SELECT started_at_ms, ended_at_ms, duration_seconds, network_type
                FROM vpn_sessions
                ORDER BY started_at_ms DESC
                LIMIT 30
                """.trimIndent(),
                null
            ).use { sesCursor ->
                while (sesCursor.moveToNext()) {
                    val dur = sesCursor.getLong(2)
                    totalDurationSec += dur
                    sessions.add(
                        mapOf(
                            "startedAtMs" to sesCursor.getLong(0),
                            "endedAtMs" to sesCursor.getLong(1),
                            "durationSeconds" to dur,
                            "networkType" to sesCursor.getString(3)
                        )
                    )
                }
            }

            val events = ArrayList<Map<String, Any>>()
            db.rawQuery(
                """
                SELECT id, timestamp_ms, domain, category_id, reason
                FROM blocked_events
                ORDER BY timestamp_ms DESC
                LIMIT 200
                """.trimIndent(),
                null
            ).use { evCursor ->
                while (evCursor.moveToNext()) {
                    events.add(
                        mapOf(
                            "id" to evCursor.getLong(0),
                            "timestampMs" to evCursor.getLong(1),
                            "domain" to evCursor.getString(2),
                            "categoryId" to evCursor.getString(3),
                            "reason" to evCursor.getString(4)
                        )
                    )
                }
            }

            return mapOf(
                "todayBlocked" to todayTotal,
                "weekBlocked" to weekTotal,
                "monthBlocked" to monthTotal,
                "dailySeries" to dailyList,
                "categoryTotals" to categoryMap,
                "totalSessionSeconds" to totalDurationSec,
                "sessions" to sessions,
                "recentEvents" to events
            )
        }
    }

    @Synchronized
    fun pruneOlderThan(retentionDays: Int, nowMs: Long = System.currentTimeMillis()) {
        if (retentionDays <= 0) return
        val cutoffKey = formatDateKey(nowMs - retentionDays.toLong() * 86_400_000L)
        val cutoffMs = nowMs - retentionDays.toLong() * 86_400_000L
        val db = writableDatabase
        db.delete("daily_category_stats", "date_key < ?", arrayOf(cutoffKey))
        db.delete("blocked_events", "timestamp_ms < ?", arrayOf(cutoffMs.toString()))
        db.delete("vpn_sessions", "started_at_ms < ?", arrayOf(cutoffMs.toString()))
    }

    @Synchronized
    fun clearAllHistory() {
        val db = writableDatabase
        db.delete("daily_category_stats", null, null)
        db.delete("blocked_events", null, null)
        db.delete("vpn_sessions", null, null)
    }

    /**
     * Persists runtime filtering configuration so the native VPN service can reload identically
     * on Always-On VPN start or reboot even before Flutter UI opens.
     */
    @Synchronized
    fun saveRuntimeConfig(config: Map<String, Any?>) {
        val enabledCategories = (config["enabledCategories"] as? List<*>)
            ?.mapNotNull { it?.toString() }
            ?.toSet() ?: DEFAULT_ENABLED_CATEGORIES

        val customAllow = (config["allowRules"] as? List<*>)
            ?.mapNotNull { parseRuleMap(it, isAllow = true) } ?: emptyList()
        val customBlock = (config["blockRules"] as? List<*>)
            ?.mapNotNull { parseRuleMap(it, isAllow = false) } ?: emptyList()

        val focusActive = config["focusActive"] as? Boolean ?: false
        val focusModeName = config["focusModeName"] as? String ?: ""
        val focusCategories = (config["focusCategories"] as? List<*>)
            ?.mapNotNull { it?.toString() }?.toSet() ?: emptySet()
        val focusDomains = (config["focusDomains"] as? List<*>)
            ?.mapNotNull { DomainNormalizer.normalize(it?.toString()) }?.toSet() ?: emptySet()
        val focusExpiresAt = (config["focusExpiresAtMs"] as? Number)?.toLong()

        val safeSearch = config["safeSearchEnabled"] as? Boolean ?: true
        val youtubeRestricted = config["youtubeRestrictedEnabled"] as? Boolean ?: false
        val detailedLogging = config["detailedLoggingEnabled"] as? Boolean ?: false
        val blockedAlerts = config["blockedAlertsEnabled"] as? Boolean ?: false
        val useNxDomain = config["useNxDomain"] as? Boolean ?: true
        val dnsProviderId = config["dnsProviderId"] as? String ?: "cloudflare_family"
        val useDoh = config["useDoh"] as? Boolean ?: false
        val customDnsPrimary = config["customDnsPrimary"] as? String
        val customDnsSecondary = config["customDnsSecondary"] as? String

        prefs.edit()
            .putStringSet("enabled_categories", enabledCategories)
            .putBoolean("focus_active", focusActive)
            .putString("focus_mode_name", focusModeName)
            .putStringSet("focus_categories", focusCategories)
            .putStringSet("focus_domains", focusDomains)
            .putLong("focus_expires_at", focusExpiresAt ?: -1L)
            .putBoolean("safe_search", safeSearch)
            .putBoolean("youtube_restricted", youtubeRestricted)
            .putBoolean("detailed_logging", detailedLogging)
            .putBoolean("blocked_alerts", blockedAlerts)
            .putBoolean("use_nxdomain", useNxDomain)
            .putString("dns_provider_id", dnsProviderId)
            .putBoolean("use_doh", useDoh)
            .putString("custom_dns_primary", customDnsPrimary)
            .putString("custom_dns_secondary", customDnsSecondary)
            .apply()

        val db = writableDatabase
        db.beginTransaction()
        try {
            db.delete("custom_rules_mirror", null, null)
            for (rule in customAllow + customBlock) {
                val values = ContentValues().apply {
                    put("domain", rule.domain)
                    put("is_allow", if (rule.isAllow) 1 else 0)
                    put("include_subdomains", if (rule.includeSubdomains) 1 else 0)
                    if (rule.expiresAtMs != null) {
                        put("expires_at_ms", rule.expiresAtMs)
                    } else {
                        putNull("expires_at_ms")
                    }
                }
                db.insert("custom_rules_mirror", null, values)
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    fun isDetailedLoggingEnabled(): Boolean = prefs.getBoolean("detailed_logging", false)
    fun isBlockedAlertsEnabled(): Boolean = prefs.getBoolean("blocked_alerts", false)
    fun useNxDomainResponse(): Boolean = prefs.getBoolean("use_nxdomain", true)
    fun getDnsProviderId(): String = prefs.getString("dns_provider_id", "cloudflare_family") ?: "cloudflare_family"
    fun useDoh(): Boolean = prefs.getBoolean("use_doh", false)
    fun getCustomDnsPrimary(): String? = prefs.getString("custom_dns_primary", null)
    fun getCustomDnsSecondary(): String? = prefs.getString("custom_dns_secondary", null)

    fun loadRuleSnapshot(): RuleSnapshot {
        val enabledCategories = prefs.getStringSet("enabled_categories", DEFAULT_ENABLED_CATEGORIES)
            ?: DEFAULT_ENABLED_CATEGORIES
        val focusActive = prefs.getBoolean("focus_active", false)
        val focusModeName = prefs.getString("focus_mode_name", "") ?: ""
        val focusCategories = prefs.getStringSet("focus_categories", emptySet()) ?: emptySet()
        val focusDomains = prefs.getStringSet("focus_domains", emptySet()) ?: emptySet()
        val focusExpRaw = prefs.getLong("focus_expires_at", -1L)
        val focusExpiresAt = if (focusExpRaw > 0L) focusExpRaw else null

        val allowExact = HashSet<String>()
        val allowWildcard = HashSet<String>()
        val blockExact = HashMap<String, CustomRuleEntry>()
        val blockWildcard = HashMap<String, CustomRuleEntry>()

        readableDatabase.rawQuery(
            "SELECT domain, is_allow, include_subdomains, expires_at_ms FROM custom_rules_mirror",
            null
        ).use { c ->
            while (c.moveToNext()) {
                val dom = c.getString(0)
                val isAllow = c.getInt(1) == 1
                val sub = c.getInt(2) == 1
                val exp = if (c.isNull(3)) null else c.getLong(3)
                if (isAllow) {
                    if (sub) allowWildcard.add(dom) else allowExact.add(dom)
                } else {
                    val entry = CustomRuleEntry(dom, isAllow = false, includeSubdomains = sub, expiresAtMs = exp)
                    if (sub) blockWildcard[dom] = entry else blockExact[dom] = entry
                }
            }
        }

        val index = loadOrInitializeDomainIndex()

        return RuleSnapshot(
            allowExact = allowExact,
            allowWildcard = allowWildcard,
            blockCustomExact = blockExact,
            blockCustomWildcard = blockWildcard,
            enabledCategories = enabledCategories,
            categoryIndex = index,
            focusConfig = FocusRuleConfig(
                isActive = focusActive,
                modeName = focusModeName,
                restrictedCategories = focusCategories,
                customFocusDomains = focusDomains,
                expiresAtMs = focusExpiresAt
            ),
            safeSearchEnabled = prefs.getBoolean("safe_search", true),
            youtubeRestrictedEnabled = prefs.getBoolean("youtube_restricted", false),
            blockFirefoxDohCanary = true
        )
    }

    /**
     * Atomically writes a validated gzipped binary snapshot of `(domain -> categoryId)` entries
     * with a trailing CRC32 checksum, backing up the previous valid database for instant rollback.
     */
    @Synchronized
    fun writeBlocklistSnapshotAtomically(entries: Map<String, String>): Boolean {
        val tempFile = File(blocklistDir, "staging_blocklist.bin.gz")
        return try {
            val crc = CRC32()
            DataOutputStream(BufferedOutputStream(GZIPOutputStream(FileOutputStream(tempFile)))).use { out ->
                out.writeInt(SNAPSHOT_MAGIC)
                out.writeInt(SNAPSHOT_VERSION)
                out.writeInt(entries.size)
                for ((domain, category) in entries) {
                    val domBytes = domain.toByteArray(Charsets.US_ASCII)
                    val catBytes = category.toByteArray(Charsets.UTF_8)
                    out.writeShort(domBytes.size)
                    out.write(domBytes)
                    out.writeShort(catBytes.size)
                    out.write(catBytes)
                    crc.update(domBytes)
                    crc.update(catBytes)
                }
                out.writeLong(crc.value)
            }

            // Verify temp file loads cleanly before swapping
            val verified = readSnapshotFile(tempFile) ?: return false
            if (verified.isEmpty()) return false

            if (activeSnapshotFile.exists()) {
                activeSnapshotFile.copyTo(backupSnapshotFile, overwrite = true)
            }
            if (!tempFile.renameTo(activeSnapshotFile)) {
                tempFile.copyTo(activeSnapshotFile, overwrite = true)
                tempFile.delete()
            }
            prefs.edit()
                .putLong("last_blocklist_update_ms", System.currentTimeMillis())
                .putInt("last_blocklist_domain_count", verified.size)
                .apply()
            true
        } catch (_: Exception) {
            tempFile.delete()
            false
        }
    }

    @Synchronized
    fun readActiveBlocklistMap(): Map<String, String> {
        if (activeSnapshotFile.exists()) {
            val primary = readSnapshotFile(activeSnapshotFile)
            if (primary != null && primary.isNotEmpty()) {
                return primary
            }
        }
        // Rollback to previous valid snapshot if active file was corrupted
        if (backupSnapshotFile.exists()) {
            val backup = readSnapshotFile(backupSnapshotFile)
            if (backup != null && backup.isNotEmpty()) {
                backupSnapshotFile.copyTo(activeSnapshotFile, overwrite = true)
                return backup
            }
        }
        // First launch or empty: seed from bundled starter blocklist asset
        val starter = loadBundledStarterMap()
        if (starter.isNotEmpty()) {
            writeBlocklistSnapshotAtomically(starter)
        }
        return starter
    }

    private fun loadOrInitializeDomainIndex(): CompactDomainIndex {
        val map = readActiveBlocklistMap()
        return CompactDomainIndex.build(map)
    }

    private fun readSnapshotFile(file: File): Map<String, String>? {
        return try {
            val crc = CRC32()
            DataInputStream(BufferedInputStream(GZIPInputStream(FileInputStream(file)))).use { input ->
                val magic = input.readInt()
                val version = input.readInt()
                if (magic != SNAPSHOT_MAGIC || version != SNAPSHOT_VERSION) return null
                val count = input.readInt()
                if (count < 0 || count > 2_000_000) return null
                val result = HashMap<String, String>(count)
                for (i in 0 until count) {
                    val dLen = input.readUnsignedShort()
                    val dBytes = ByteArray(dLen)
                    input.readFully(dBytes)
                    val cLen = input.readUnsignedShort()
                    val cBytes = ByteArray(cLen)
                    input.readFully(cBytes)
                    crc.update(dBytes)
                    crc.update(cBytes)
                    result[String(dBytes, Charsets.US_ASCII)] = String(cBytes, Charsets.UTF_8)
                }
                val expectedCrc = input.readLong()
                if (expectedCrc != crc.value) return null
                result
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun loadBundledStarterMap(): Map<String, String> {
        val result = HashMap<String, String>(512)
        try {
            context.assets.open("blocklists/starter_domains.txt").use { stream ->
                BufferedReader(InputStreamReader(stream)).useLines { lines ->
                    var currentCategory = "malware"
                    for (line in lines) {
                        val trimmed = line.trim()
                        if (trimmed.isEmpty()) continue
                        if (trimmed.startsWith("# category:")) {
                            currentCategory = trimmed.substringAfter("# category:").trim()
                            continue
                        }
                        if (trimmed.startsWith("#")) continue
                        val domain = DomainNormalizer.normalize(trimmed) ?: continue
                        result[domain] = currentCategory
                    }
                }
            }
        } catch (_: Exception) {
            // Asset fallback handled gracefully
        }
        return result
    }

    @Synchronized
    fun upsertSourceMeta(meta: BlocklistSourceMeta) {
        val values = ContentValues().apply {
            put("source_id", meta.sourceId)
            put("category_id", meta.categoryId)
            put("url", meta.url)
            put("license", meta.license)
            put("last_updated_ms", meta.lastUpdatedMs)
            put("domain_count", meta.domainCount)
            put("status", meta.status)
            put("error_message", meta.errorMessage)
        }
        writableDatabase.insertWithOnConflict(
            "blocklist_meta",
            null,
            values,
            SQLiteDatabase.CONFLICT_REPLACE
        )
    }

    @Synchronized
    fun getBlocklistMetaSummary(): Map<String, Any?> {
        val sources = ArrayList<Map<String, Any?>>()
        readableDatabase.rawQuery(
            "SELECT source_id, category_id, url, license, last_updated_ms, domain_count, status, error_message FROM blocklist_meta ORDER BY source_id ASC",
            null
        ).use { c ->
            while (c.moveToNext()) {
                sources.add(
                    mapOf(
                        "sourceId" to c.getString(0),
                        "categoryId" to c.getString(1),
                        "url" to c.getString(2),
                        "license" to c.getString(3),
                        "lastUpdatedMs" to c.getLong(4),
                        "domainCount" to c.getInt(5),
                        "status" to c.getString(6),
                        "errorMessage" to c.getString(7)
                    )
                )
            }
        }
        return mapOf(
            "lastUpdatedMs" to prefs.getLong("last_blocklist_update_ms", 0L),
            "totalDomains" to prefs.getInt("last_blocklist_domain_count", 0),
            "sources" to sources
        )
    }

    private fun parseRuleMap(raw: Any?, isAllow: Boolean): CustomRuleEntry? {
        val map = raw as? Map<*, *> ?: return null
        val dom = DomainNormalizer.normalize(map["domain"]?.toString()) ?: return null
        val sub = map["includeSubdomains"] as? Boolean ?: true
        val exp = (map["expiresAtMs"] as? Number)?.toLong()
        return CustomRuleEntry(dom, isAllow, sub, exp)
    }

    private fun formatDateKey(timeMs: Long): String {
        val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        return fmt.format(Date(timeMs))
    }

    companion object {
        private const val DB_NAME = "safeshield_native.db"
        private const val DB_VERSION = 1
        private const val CONFIG_PREFS = "safeshield_native_config"
        private const val SNAPSHOT_MAGIC = 0x5353424C // "SSBL"
        private const val SNAPSHOT_VERSION = 1

        val DEFAULT_ENABLED_CATEGORIES = setOf(
            "adult_porn",
            "explicit_content",
            "adult_ads",
            "gambling",
            "malware",
            "phishing",
            "scams",
            "piracy",
            "harmful_downloads"
        )
    }
}
