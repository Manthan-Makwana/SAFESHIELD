package com.safeshield.safeshield.filter

import java.net.IDN
import java.util.Locale

/**
 * Normalizes, validates, and extracts domain names for consistent matching across
 * DNS queries, hosts files, ABP/wildcard blocklists, and user-entered custom rules.
 */
object DomainNormalizer {

    private val HOSTNAME_LABEL_REGEX = Regex("^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$")
    private val IPV4_REGEX = Regex("^\\d{1,3}(?:\\.\\d{1,3}){3}$")

    /**
     * Normalizes a raw domain or URL-like input into a canonical ASCII (Punycode) lowercase
     * domain without trailing dots, ports, schemes, or paths.
     *
     * Returns `null` if the input cannot represent a valid DNS hostname.
     */
    fun normalize(raw: String?): String? {
        if (raw == null) return null
        var candidate = raw.trim()
        if (candidate.isEmpty()) return null

        // Strip scheme if pasted from browser
        val schemeIdx = candidate.indexOf("://")
        if (schemeIdx >= 0) {
            candidate = candidate.substring(schemeIdx + 3)
        }

        // Strip leading wildcards like *. or || (ABP)
        if (candidate.startsWith("||")) {
            candidate = candidate.substring(2)
        }
        if (candidate.startsWith("*.")) {
            candidate = candidate.substring(2)
        } else if (candidate.startsWith(".")) {
            candidate = candidate.substring(1)
        }

        // Strip path, query, fragment, ABP suffix (^), and credentials
        val atIdx = candidate.indexOf('@')
        if (atIdx >= 0) {
            candidate = candidate.substring(atIdx + 1)
        }
        val cutIdx = candidate.indexOfAny(charArrayOf('/', '?', '#', '^', ' ', '\t'))
        if (cutIdx >= 0) {
            candidate = candidate.substring(0, cutIdx)
        }

        // Strip port if present (non-IPv6 bracket form)
        val colonIdx = candidate.indexOf(':')
        if (colonIdx >= 0) {
            candidate = candidate.substring(0, colonIdx)
        }

        candidate = candidate.trim().trimEnd('.').lowercase(Locale.ROOT)
        if (candidate.isEmpty() || candidate.length > 253) return null
        if (IPV4_REGEX.matches(candidate)) return null

        val ascii = try {
            IDN.toASCII(candidate, IDN.ALLOW_UNASSIGNED).lowercase(Locale.ROOT).trimEnd('.')
        } catch (_: IllegalArgumentException) {
            return null
        }

        if (ascii.isEmpty() || ascii.length > 253) return null
        val labels = ascii.split('.')
        if (labels.size < 2) return null

        for (label in labels) {
            if (!HOSTNAME_LABEL_REGEX.matches(label)) {
                return null
            }
        }
        return ascii
    }

    /**
     * Parses a single line from a hosts file, plain domain list, or AdBlock-style DNS list.
     * Returns `null` for comments, localhost entries, IP-only lines, or unsupported patterns.
     */
    fun parseBlocklistLine(line: String): String? {
        val trimmed = line.trim()
        if (trimmed.isEmpty() ||
            trimmed.startsWith("#") ||
            trimmed.startsWith("!") ||
            trimmed.startsWith("[") ||
            trimmed.startsWith("@@")
        ) {
            return null
        }

        // Strip inline comments
        val hashIdx = trimmed.indexOf('#')
        val clean = (if (hashIdx >= 0) trimmed.substring(0, hashIdx) else trimmed).trim()
        if (clean.isEmpty()) return null

        // AdBlock / ABP domain syntax: ||example.com^ or ||example.com^$...
        if (clean.startsWith("||")) {
            val endIdx = clean.indexOf('^', startIndex = 2)
            val rawDomain = if (endIdx > 2) clean.substring(2, endIdx) else clean.substring(2)
            // Skip regex or path rules
            if (rawDomain.contains('*') || rawDomain.contains('/')) return null
            return normalizeAndFilterLocalhost(rawDomain)
        }

        // Wildcard syntax: *.example.com
        if (clean.startsWith("*.")) {
            return normalizeAndFilterLocalhost(clean.substring(2))
        }

        // Hosts syntax: "0.0.0.0 example.com" or "127.0.0.1 example.com"
        val parts = clean.split(Regex("\\s+"))
        val token = when {
            parts.size >= 2 && (parts[0] == "0.0.0.0" || parts[0] == "127.0.0.1" || parts[0] == "::" || parts[0] == "::1") -> parts[1]
            parts.size == 1 -> parts[0]
            else -> return null
        }
        return normalizeAndFilterLocalhost(token)
    }

    private fun normalizeAndFilterLocalhost(raw: String): String? {
        val normalized = normalize(raw) ?: return null
        return when (normalized) {
            "localhost",
            "localhost.localdomain",
            "local",
            "broadcasthost",
            "ip6-localhost",
            "ip6-loopback" -> null
            else -> normalized
        }
    }
}
