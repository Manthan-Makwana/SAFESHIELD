package com.safeshield.safeshield.filter

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class DomainNormalizerTest {

    @Test
    fun normalizeHandlesStandardAndMessyInputs() {
        assertEquals("example.com", DomainNormalizer.normalize("Example.COM."))
        assertEquals("sub.example.com", DomainNormalizer.normalize("https://sub.example.com/path?a=1#frag"))
        assertEquals("example.org", DomainNormalizer.normalize("*.example.org"))
        assertEquals("tracker.example.net", DomainNormalizer.normalize("||tracker.example.net^"))
        assertEquals("xn--bcher-kva.example", DomainNormalizer.normalize("bücher.example"))
    }

    @Test
    fun normalizeRejectsInvalidInputsAndRawIps() {
        assertNull(DomainNormalizer.normalize(null))
        assertNull(DomainNormalizer.normalize(""))
        assertNull(DomainNormalizer.normalize("   "))
        assertNull(DomainNormalizer.normalize("localhost"))
        assertNull(DomainNormalizer.normalize("127.0.0.1"))
        assertNull(DomainNormalizer.normalize("bad domain.com"))
        assertNull(DomainNormalizer.normalize("-invalid.com"))
    }

    @Test
    fun parseBlocklistLineSupportsHostsAdblockWildcardAndComments() {
        assertNull(DomainNormalizer.parseBlocklistLine("# comment"))
        assertNull(DomainNormalizer.parseBlocklistLine("! adblock comment"))
        assertNull(DomainNormalizer.parseBlocklistLine("127.0.0.1 localhost"))
        assertNull(DomainNormalizer.parseBlocklistLine("0.0.0.0 localhost.localdomain"))
        assertEquals("ads.example.com", DomainNormalizer.parseBlocklistLine("0.0.0.0 ads.example.com # inline"))
        assertEquals("tracker.example.com", DomainNormalizer.parseBlocklistLine("127.0.0.1 tracker.example.com"))
        assertEquals("malware.example.org", DomainNormalizer.parseBlocklistLine("||malware.example.org^"))
        assertEquals("gambling.example.net", DomainNormalizer.parseBlocklistLine("*.gambling.example.net"))
        assertEquals("plain.example.io", DomainNormalizer.parseBlocklistLine("plain.example.io"))
    }
}
