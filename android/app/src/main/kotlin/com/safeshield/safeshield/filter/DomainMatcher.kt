package com.safeshield.safeshield.filter

import java.nio.charset.StandardCharsets
import java.util.concurrent.atomic.AtomicReference

/**
 * Outcome of evaluating a queried domain against SafeShield's active rule snapshot.
 */
sealed class FilterDecision {
    data object Allow : FilterDecision()
    data class AllowByAllowlist(val matchedRule: String) : FilterDecision()
    data class Block(
        val categoryId: String,
        val matchedDomain: String,
        val reason: BlockReason
    ) : FilterDecision()
}

enum class BlockReason {
    CUSTOM_BLOCKLIST,
    FOCUS_MODE,
    CATEGORY_FILTER,
    DOH_CANARY
}

data class CustomRuleEntry(
    val domain: String,
    val isAllow: Boolean,
    val includeSubdomains: Boolean = true,
    val expiresAtMs: Long? = null
)

data class FocusRuleConfig(
    val isActive: Boolean = false,
    val modeName: String = "",
    val restrictedCategories: Set<String> = emptySet(),
    val customFocusDomains: Set<String> = emptySet(),
    val expiresAtMs: Long? = null
)

/**
 * Compact, zero-collision-false-positive open-addressed hash table for hundreds of thousands
 * of normalized ASCII domains with minimal heap footprint (~2.5-4 MB for 200k domains).
 *
 * Uses a flat UTF-8 byte arena + open-addressed 64-bit hash slots storing:
 *  - `offsets[slot]` = 1-based byte offset in `arena` (0 = empty)
 *  - `lengths[slot]` = domain byte length
 *  - `categoryIds[slot]` = index into `categoryPalette`
 */
class CompactDomainIndex private constructor(
    private val arena: ByteArray,
    private val tableSize: Int,
    private val hashes: LongArray,
    private val offsets: IntArray,
    private val lengths: ShortArray,
    private val categoryIndices: ShortArray,
    private val categoryPalette: Array<String>
) {
    val size: Int = offsets.count { it != 0 }

    /**
     * Looks up `domainBytes` `[start..end)` in O(1) expected time with zero String allocation.
     */
    fun findCategory(domainBytes: ByteArray, start: Int, end: Int): String? {
        if (tableSize == 0) return null
        val len = end - start
        if (len <= 0 || len > Short.MAX_VALUE) return null
        val hash = fnv1a64(domainBytes, start, end)
        val mask = tableSize - 1
        var slot = (hash xor (hash ushr 32)).toInt() and mask

        while (true) {
            val offsetPlusOne = offsets[slot]
            if (offsetPlusOne == 0) {
                return null
            }
            if (hashes[slot] == hash && lengths[slot].toInt() == len) {
                val base = offsetPlusOne - 1
                if (equalsSlice(arena, base, domainBytes, start, len)) {
                    return categoryPalette[categoryIndices[slot].toInt()]
                }
            }
            slot = (slot + 1) and mask
        }
    }

    private fun equalsSlice(
        a: ByteArray,
        aStart: Int,
        b: ByteArray,
        bStart: Int,
        len: Int
    ): Boolean {
        for (i in 0 until len) {
            if (a[aStart + i] != b[bStart + i]) return false
        }
        return true
    }

    companion object {
        val EMPTY = CompactDomainIndex(
            arena = ByteArray(0),
            tableSize = 0,
            hashes = LongArray(0),
            offsets = IntArray(0),
            lengths = ShortArray(0),
            categoryIndices = ShortArray(0),
            categoryPalette = emptyArray()
        )

        fun build(entries: Map<String, String>): CompactDomainIndex {
            if (entries.isEmpty()) return EMPTY

            val paletteList = ArrayList<String>(16)
            val paletteMap = HashMap<String, Short>(16)
            var totalBytes = 0

            for ((domain, category) in entries) {
                totalBytes += domain.length
                if (!paletteMap.containsKey(category)) {
                    paletteMap[category] = paletteList.size.toShort()
                    paletteList.add(category)
                }
            }

            // Load factor <= 0.65 using power-of-two capacity
            var cap = 16
            val needed = (entries.size / 0.65).toInt() + 1
            while (cap < needed) {
                cap = cap shl 1
            }

            val arena = ByteArray(totalBytes)
            val hashes = LongArray(cap)
            val offsets = IntArray(cap)
            val lengths = ShortArray(cap)
            val categoryIndices = ShortArray(cap)
            val mask = cap - 1
            var cursor = 0

            for ((domain, category) in entries) {
                val bytes = domain.toByteArray(StandardCharsets.US_ASCII)
                val len = bytes.size
                if (len == 0 || len > 255) continue
                System.arraycopy(bytes, 0, arena, cursor, len)
                val hash = fnv1a64(bytes, 0, len)
                var slot = (hash xor (hash ushr 32)).toInt() and mask
                while (offsets[slot] != 0) {
                    slot = (slot + 1) and mask
                }
                hashes[slot] = hash
                offsets[slot] = cursor + 1
                lengths[slot] = len.toShort()
                categoryIndices[slot] = paletteMap.getValue(category)
                cursor += len
            }

            return CompactDomainIndex(
                arena = arena,
                tableSize = cap,
                hashes = hashes,
                offsets = offsets,
                lengths = lengths,
                categoryIndices = categoryIndices,
                categoryPalette = paletteList.toTypedArray()
            )
        }

        private fun fnv1a64(bytes: ByteArray, start: Int, end: Int): Long {
            var h = -3750763034362895579L // 0xcbf29ce484222325
            for (i in start until end) {
                h = h xor (bytes[i].toLong() and 0xffL)
                h *= 1099511628211L // 0x100000001b3
            }
            return h
        }
    }
}

/**
 * Immutable atomic snapshot of all active rules used on the hot packet path.
 */
data class RuleSnapshot(
    val allowExact: Set<String> = emptySet(),
    val allowWildcard: Set<String> = emptySet(),
    val blockCustomExact: Map<String, CustomRuleEntry> = emptyMap(),
    val blockCustomWildcard: Map<String, CustomRuleEntry> = emptyMap(),
    val enabledCategories: Set<String> = emptySet(),
    val categoryIndex: CompactDomainIndex = CompactDomainIndex.EMPTY,
    val focusConfig: FocusRuleConfig = FocusRuleConfig(),
    val safeSearchEnabled: Boolean = true,
    val youtubeRestrictedEnabled: Boolean = false,
    val blockFirefoxDohCanary: Boolean = true
)

/**
 * Thread-safe, lock-free domain matcher with deterministic rule precedence:
 *   1. Custom Allowlist (exact then parent subdomain) -> ALWAYS ALLOWED
 *   2. Custom Blocklist (exact then parent subdomain, ignoring expired rules) -> BLOCKED
 *   3. Firefox DoH Canary (`use-application-dns.net`) when enabled -> NXDOMAIN signal
 *   4. Active Focus Mode (custom focus domains or focus-restricted categories) -> BLOCKED
 *   5. Enabled Category Blocklists (exact + subdomain walk) -> BLOCKED
 */
class DomainMatcher {
    private val snapshotRef = AtomicReference(RuleSnapshot())

    fun updateSnapshot(snapshot: RuleSnapshot) {
        snapshotRef.set(snapshot)
    }

    fun currentSnapshot(): RuleSnapshot = snapshotRef.get()

    fun evaluate(rawDomain: String, nowMs: Long = System.currentTimeMillis()): FilterDecision {
        val domain = DomainNormalizer.normalize(rawDomain) ?: return FilterDecision.Allow
        val snap = snapshotRef.get()

        // 1. Custom Allowlist precedence (exact, then subdomain ancestors)
        if (snap.allowExact.contains(domain)) {
            return FilterDecision.AllowByAllowlist(domain)
        }
        val allowParent = findMatchingAncestor(domain, snap.allowWildcard)
        if (allowParent != null) {
            return FilterDecision.AllowByAllowlist(allowParent)
        }

        // 2. Custom Blocklist precedence
        val exactBlock = snap.blockCustomExact[domain]
        if (exactBlock != null && (exactBlock.expiresAtMs == null || exactBlock.expiresAtMs > nowMs)) {
            return FilterDecision.Block("custom_blocklist", domain, BlockReason.CUSTOM_BLOCKLIST)
        }
        val wildcardBlock = findMatchingAncestorEntry(domain, snap.blockCustomWildcard, nowMs)
        if (wildcardBlock != null) {
            return FilterDecision.Block("custom_blocklist", wildcardBlock.domain, BlockReason.CUSTOM_BLOCKLIST)
        }

        // 3. Mozilla documented canary domain so Firefox falls back to OS DNS instead of bypassing via DoH
        if (snap.blockFirefoxDohCanary && domain == "use-application-dns.net") {
            return FilterDecision.Block("doh_canary", domain, BlockReason.DOH_CANARY)
        }

        // 4. Focus mode custom domains (active & non-expired)
        val focus = snap.focusConfig
        val focusActive = focus.isActive && (focus.expiresAtMs == null || focus.expiresAtMs > nowMs)
        if (focusActive) {
            val focusDomainMatch = findMatchingAncestor(domain, focus.customFocusDomains)
            if (focusDomainMatch != null) {
                return FilterDecision.Block("focus_distractions", focusDomainMatch, BlockReason.FOCUS_MODE)
            }
        }

        // 5. Category & Focus-category lookup via CompactDomainIndex (zero-allocation suffix walk)
        val ascii = domain.toByteArray(StandardCharsets.US_ASCII)
        var offset = 0
        while (offset < ascii.size) {
            val cat = snap.categoryIndex.findCategory(ascii, offset, ascii.size)
            if (cat != null) {
                val matchedSubdomain = String(ascii, offset, ascii.size - offset, StandardCharsets.US_ASCII)
                if (focusActive && focus.restrictedCategories.contains(cat)) {
                    return FilterDecision.Block(cat, matchedSubdomain, BlockReason.FOCUS_MODE)
                }
                if (snap.enabledCategories.contains(cat)) {
                    return FilterDecision.Block(cat, matchedSubdomain, BlockReason.CATEGORY_FILTER)
                }
            }
            val nextDot = indexOfDot(ascii, offset)
            if (nextDot < 0) break
            offset = nextDot + 1
        }

        return FilterDecision.Allow
    }

    /**
     * Returns the official SafeSearch CNAME target if SafeSearch / YouTube Restricted Mode
     * applies to this queried domain, or `null` otherwise.
     */
    fun safeSearchTarget(rawDomain: String): String? {
        val domain = DomainNormalizer.normalize(rawDomain) ?: return null
        val snap = snapshotRef.get()

        if (snap.safeSearchEnabled) {
            if (domain == "www.google.com" || domain == "google.com" || isGoogleSearchCountryDomain(domain)) {
                return "forcesafesearch.google.com"
            }
            if (domain == "www.bing.com" || domain == "bing.com") {
                return "strict.bing.com"
            }
            if (domain == "duckduckgo.com" || domain == "www.duckduckgo.com" || domain == "safe.duckduckgo.com") {
                return "safe.duckduckgo.com"
            }
        }

        if (snap.youtubeRestrictedEnabled) {
            if (domain == "www.youtube.com" ||
                domain == "m.youtube.com" ||
                domain == "youtubei.googleapis.com" ||
                domain == "youtube.googleapis.com" ||
                domain == "www.youtube-nocookie.com"
            ) {
                return "restrictmoderate.youtube.com"
            }
        }

        return null
    }

    private fun isGoogleSearchCountryDomain(domain: String): Boolean {
        val stripped = if (domain.startsWith("www.")) domain.substring(4) else domain
        if (!stripped.startsWith("google.")) return false
        val tld = stripped.substring(7)
        // Common country TLDs like google.co.uk, google.de, google.fr, google.ca, google.com.au, google.co.in
        return tld.length in 2..6 && tld.all { it in 'a'..'z' || it == '.' }
    }

    private fun indexOfDot(bytes: ByteArray, start: Int): Int {
        for (i in start until bytes.size) {
            if (bytes[i] == '.'.code.toByte()) return i
        }
        return -1
    }

    private fun findMatchingAncestor(domain: String, set: Set<String>): String? {
        if (set.isEmpty()) return null
        var current = domain
        while (true) {
            if (set.contains(current)) return current
            val dot = current.indexOf('.')
            if (dot < 0 || dot + 1 >= current.length) return null
            current = current.substring(dot + 1)
        }
    }

    private fun findMatchingAncestorEntry(
        domain: String,
        map: Map<String, CustomRuleEntry>,
        nowMs: Long
    ): CustomRuleEntry? {
        if (map.isEmpty()) return null
        var current = domain
        while (true) {
            val entry = map[current]
            if (entry != null && (entry.expiresAtMs == null || entry.expiresAtMs > nowMs)) {
                return entry
            }
            val dot = current.indexOf('.')
            if (dot < 0 || dot + 1 >= current.length) return null
            current = current.substring(dot + 1)
        }
    }
}
