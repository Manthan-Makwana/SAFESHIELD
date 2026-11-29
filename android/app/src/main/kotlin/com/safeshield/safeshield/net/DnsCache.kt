package com.safeshield.safeshield.net

import java.util.Collections

/**
 * Bounded, thread-safe LRU DNS response cache keyed by (domain, qType, providerKey).
 * Cleared immediately whenever filtering rules or DNS providers change.
 */
class DnsCache(private val maxEntries: Int = 2048) {

    private data class CacheKey(
        val domain: String,
        val qType: Int,
        val providerKey: String
    )

    private class CacheEntry(
        val responseBytes: ByteArray,
        val expiresAtMs: Long
    )

    private val map: MutableMap<CacheKey, CacheEntry> = Collections.synchronizedMap(
        object : LinkedHashMap<CacheKey, CacheEntry>(256, 0.75f, true) {
            override fun removeEldestEntry(eldest: MutableMap.MutableEntry<CacheKey, CacheEntry>?): Boolean {
                return size > maxEntries
            }
        }
    )

    fun get(domain: String, qType: Int, providerKey: String, transactionId: Int): ByteArray? {
        val key = CacheKey(domain, qType, providerKey)
        val entry = map[key] ?: return null
        if (System.currentTimeMillis() >= entry.expiresAtMs) {
            map.remove(key)
            return null
        }
        return DnsPacket.withTransactionId(entry.responseBytes, transactionId)
    }

    fun put(domain: String, qType: Int, providerKey: String, responseBytes: ByteArray, ttlSeconds: Int) {
        if (responseBytes.size < 12) return
        val boundedTtl = ttlSeconds.coerceIn(30, 3600)
        val expiresAt = System.currentTimeMillis() + boundedTtl * 1000L
        map[CacheKey(domain, qType, providerKey)] = CacheEntry(responseBytes.copyOf(), expiresAt)
    }

    fun clear() {
        map.clear()
    }

    fun size(): Int = map.size
}
