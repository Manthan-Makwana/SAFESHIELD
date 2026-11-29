package com.safeshield.safeshield.data

import android.content.Context
import com.safeshield.safeshield.filter.DomainNormalizer
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.URL
import java.util.Locale
import javax.net.ssl.HttpsURLConnection

data class BlocklistSourceDefinition(
    val sourceId: String,
    val name: String,
    val categoryId: String,
    val url: String,
    val license: String,
    val defaultEnabled: Boolean
)

data class BlocklistUpdateResult(
    val success: Boolean,
    val totalDomains: Int,
    val updatedSources: Int,
    val failedSources: List<String>,
    val message: String
)

/**
 * Downloads, parses, validates, deduplicates, and atomically applies remote HTTPS domain blocklists.
 *
 * Never wipes the existing working database when remote servers fail or return invalid payloads.
 * Preserves per-source entries for any source that fails during a partial update.
 */
class BlocklistUpdater(private val context: Context, private val db: NativeDatabase) {

    fun updateAll(enabledSourceIds: Set<String>? = null): BlocklistUpdateResult {
        val existingMap = db.readActiveBlocklistMap().toMutableMap()
        val mergedMap = HashMap<String, String>(existingMap.size + 50_000)

        // Always keep bundled baseline entries so core protection never goes empty
        mergedMap.putAll(loadBundledBaseline())

        val targetSources = DEFAULT_SOURCES.filter {
            enabledSourceIds == null || enabledSourceIds.contains(it.sourceId)
        }

        val failed = ArrayList<String>()
        var succeededCount = 0
        val now = System.currentTimeMillis()

        for (source in targetSources) {
            try {
                val downloaded = downloadAndParseSource(source.url)
                if (downloaded.isEmpty()) {
                    throw IllegalStateException("Downloaded list contained 0 valid domains")
                }
                for (domain in downloaded) {
                    // Preserve higher-priority explicit categories if already categorized, else assign source category
                    mergedMap.putIfAbsent(domain, source.categoryId)
                }
                db.upsertSourceMeta(
                    BlocklistSourceMeta(
                        sourceId = source.sourceId,
                        categoryId = source.categoryId,
                        url = source.url,
                        license = source.license,
                        lastUpdatedMs = now,
                        domainCount = downloaded.size,
                        status = "updated",
                        errorMessage = null
                    )
                )
                succeededCount++
            } catch (e: Exception) {
                failed.add(source.name)
                // Preserve existing entries for this category from the last known-good snapshot
                for ((domain, cat) in existingMap) {
                    if (cat == source.categoryId) {
                        mergedMap.putIfAbsent(domain, cat)
                    }
                }
                db.upsertSourceMeta(
                    BlocklistSourceMeta(
                        sourceId = source.sourceId,
                        categoryId = source.categoryId,
                        url = source.url,
                        license = source.license,
                        lastUpdatedMs = 0L,
                        domainCount = 0,
                        status = "error",
                        errorMessage = e.message ?: "Download failed"
                    )
                )
            }
        }

        if (mergedMap.isEmpty()) {
            return BlocklistUpdateResult(
                success = false,
                totalDomains = existingMap.size,
                updatedSources = 0,
                failedSources = failed,
                message = "Blocklist update failed; retained existing database."
            )
        }

        val committed = db.writeBlocklistSnapshotAtomically(mergedMap)
        if (!committed) {
            return BlocklistUpdateResult(
                success = false,
                totalDomains = existingMap.size,
                updatedSources = succeededCount,
                failedSources = failed,
                message = "Snapshot validation failed; rolled back to previous valid database."
            )
        }

        val msg = if (failed.isEmpty()) {
            "Updated $succeededCount sources (${mergedMap.size} unique domains)."
        } else {
            "Updated $succeededCount sources (${mergedMap.size} domains). Retained cached data for: ${failed.joinToString(", ")}"
        }
        return BlocklistUpdateResult(
            success = succeededCount > 0 || failed.isEmpty(),
            totalDomains = mergedMap.size,
            updatedSources = succeededCount,
            failedSources = failed,
            message = msg
        )
    }

    private fun downloadAndParseSource(urlString: String): Set<String> {
        val url = URL(urlString)
        if (!url.protocol.equals("https", ignoreCase = true)) {
            throw SecurityException("Only HTTPS blocklist sources are permitted")
        }
        val conn = (url.openConnection() as HttpsURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 8000
            readTimeout = 15000
            setRequestProperty("User-Agent", "SafeShield-Android/1.0")
        }
        return try {
            val code = conn.responseCode
            if (code !in 200..299) {
                throw IllegalStateException("HTTP $code")
            }
            val contentType = conn.contentType?.lowercase(Locale.ROOT) ?: ""
            if (contentType.contains("text/html")) {
                throw IllegalStateException("Unexpected HTML payload instead of blocklist")
            }

            val parsed = HashSet<String>(16_384)
            var lineCount = 0
            BufferedReader(InputStreamReader(conn.inputStream)).use { reader ->
                var line: String?
                while (reader.readLine().also { line = it } != null) {
                    lineCount++
                    if (lineCount > MAX_LINES_PER_SOURCE) break
                    val domain = DomainNormalizer.parseBlocklistLine(line!!) ?: continue
                    parsed.add(domain)
                }
            }
            parsed
        } finally {
            conn.disconnect()
        }
    }

    private fun loadBundledBaseline(): Map<String, String> {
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
            // Safe fallback
        }
        return result
    }

    companion object {
        private const val MAX_LINES_PER_SOURCE = 450_000

        /**
         * Curated open-source domain lists with verified URLs and explicit licensing metadata.
         *
         * Note: HaGeZi lists are licensed under GPL-3.0; StevenBlack hosts under MIT;
         * abuse.ch URLhaus under CC0. SafeShield fetches them directly on-device on user/scheduled
         * updates and displays full attribution in Open-Source Licenses.
         */
        val DEFAULT_SOURCES = listOf(
            BlocklistSourceDefinition(
                sourceId = "stevenblack_unified",
                name = "StevenBlack Ads & Malware",
                categoryId = "ads",
                url = "https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts",
                license = "MIT License",
                defaultEnabled = true
            ),
            BlocklistSourceDefinition(
                sourceId = "stevenblack_porn",
                name = "StevenBlack Adult Extension",
                categoryId = "adult_porn",
                url = "https://raw.githubusercontent.com/StevenBlack/hosts/master/extensions/porn/clefspeare13/hosts",
                license = "MIT License",
                defaultEnabled = true
            ),
            BlocklistSourceDefinition(
                sourceId = "stevenblack_gambling",
                name = "StevenBlack Gambling Extension",
                categoryId = "gambling",
                url = "https://raw.githubusercontent.com/StevenBlack/hosts/master/extensions/gambling/hosts",
                license = "MIT License",
                defaultEnabled = true
            ),
            BlocklistSourceDefinition(
                sourceId = "stevenblack_social",
                name = "StevenBlack Social Extension",
                categoryId = "social_media",
                url = "https://raw.githubusercontent.com/StevenBlack/hosts/master/extensions/social/hosts",
                license = "MIT License",
                defaultEnabled = true
            ),
            BlocklistSourceDefinition(
                sourceId = "hagezi_tif",
                name = "HaGeZi Threat Intelligence (Malware/Phishing)",
                categoryId = "malware",
                url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/wildcard/tif-onlydomains.txt",
                license = "GPL-3.0",
                defaultEnabled = true
            ),
            BlocklistSourceDefinition(
                sourceId = "hagezi_nsfw",
                name = "HaGeZi NSFW Domains",
                categoryId = "adult_porn",
                url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/wildcard/nsfw-onlydomains.txt",
                license = "GPL-3.0",
                defaultEnabled = false
            ),
            BlocklistSourceDefinition(
                sourceId = "hagezi_gambling",
                name = "HaGeZi Gambling Domains",
                categoryId = "gambling",
                url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/wildcard/gambling-onlydomains.txt",
                license = "GPL-3.0",
                defaultEnabled = false
            )
        )
    }
}
