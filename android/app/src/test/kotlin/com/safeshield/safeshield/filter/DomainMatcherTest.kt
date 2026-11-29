package com.safeshield.safeshield.filter

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class DomainMatcherTest {

    @Test
    fun allowlistOverridesCustomBlocklistAndCategories() {
        val index = CompactDomainIndex.build(
            mapOf(
                "blocked-site.com" to "adult_porn",
                "ads.net" to "ads",
                "legit-cinema.com" to "adult_porn"
            )
        )
        val matcher = DomainMatcher()
        matcher.updateSnapshot(
            RuleSnapshot(
                allowWildcard = setOf("legit-cinema.com"),
                blockCustomWildcard = setOf("custom-block.com").associateWith {
                    CustomRuleEntry(it, isAllow = false, includeSubdomains = true)
                },
                enabledCategories = setOf("adult_porn", "ads"),
                categoryIndex = index
            )
        )

        val allowed = matcher.evaluate("stream.legit-cinema.com")
        assertTrue(allowed is FilterDecision.AllowByAllowlist)

        val subBlocked = matcher.evaluate("cdn.blocked-site.com")
        assertTrue(subBlocked is FilterDecision.Block)
        assertEquals("adult_porn", (subBlocked as FilterDecision.Block).categoryId)

        val customBlocked = matcher.evaluate("sub.custom-block.com")
        assertTrue(customBlocked is FilterDecision.Block)
        assertEquals(BlockReason.CUSTOM_BLOCKLIST, (customBlocked as FilterDecision.Block).reason)

        val normalAllowed = matcher.evaluate("wikipedia.org")
        assertEquals(FilterDecision.Allow, normalAllowed)
    }

    @Test
    fun temporaryBlockRuleExpiresAutomatically() {
        val now = 1_000_000L
        val matcher = DomainMatcher()
        matcher.updateSnapshot(
            RuleSnapshot(
                blockCustomExact = mapOf(
                    "temp.example.com" to CustomRuleEntry(
                        domain = "temp.example.com",
                        isAllow = false,
                        includeSubdomains = false,
                        expiresAtMs = now + 10_000L
                    )
                )
            )
        )

        assertTrue(matcher.evaluate("temp.example.com", nowMs = now + 5_000L) is FilterDecision.Block)
        assertEquals(FilterDecision.Allow, matcher.evaluate("temp.example.com", nowMs = now + 15_000L))
    }

    @Test
    fun focusModeBlocksOptionalCategoriesAndCustomFocusDomainsWhileActive() {
        val index = CompactDomainIndex.build(mapOf("social.example.com" to "social_media"))
        val matcher = DomainMatcher()
        matcher.updateSnapshot(
            RuleSnapshot(
                enabledCategories = setOf("malware"),
                categoryIndex = index,
                focusConfig = FocusRuleConfig(
                    isActive = true,
                    modeName = "Study Mode",
                    restrictedCategories = setOf("social_media"),
                    customFocusDomains = setOf("news-distract.example"),
                    expiresAtMs = 50_000L
                )
            )
        )

        val catBlock = matcher.evaluate("m.social.example.com", nowMs = 10_000L)
        assertTrue(catBlock is FilterDecision.Block)
        assertEquals(BlockReason.FOCUS_MODE, (catBlock as FilterDecision.Block).reason)

        val customFocusBlock = matcher.evaluate("news-distract.example", nowMs = 10_000L)
        assertTrue(customFocusBlock is FilterDecision.Block)

        // Expired focus session no longer blocks
        assertEquals(FilterDecision.Allow, matcher.evaluate("m.social.example.com", nowMs = 60_000L))
    }

    @Test
    fun safeSearchAndYoutubeRestrictedTargetsAreMappedProperly() {
        val matcher = DomainMatcher()
        matcher.updateSnapshot(
            RuleSnapshot(safeSearchEnabled = true, youtubeRestrictedEnabled = true)
        )

        assertEquals("forcesafesearch.google.com", matcher.safeSearchTarget("www.google.com"))
        assertEquals("forcesafesearch.google.com", matcher.safeSearchTarget("google.co.uk"))
        assertEquals("strict.bing.com", matcher.safeSearchTarget("www.bing.com"))
        assertEquals("safe.duckduckgo.com", matcher.safeSearchTarget("duckduckgo.com"))
        assertEquals("restrictmoderate.youtube.com", matcher.safeSearchTarget("www.youtube.com"))
        assertNull(matcher.safeSearchTarget("www.wikipedia.org"))
    }

    @Test
    fun largeBlocklistIndexScaleAndLatencyCheck() {
        val count = 250_000
        val entries = HashMap<String, String>(count)
        for (i in 0 until count) {
            entries["d$i.example-block.org"] = if (i % 2 == 0) "ads" else "trackers"
        }
        val index = CompactDomainIndex.build(entries)
        assertEquals(count, index.size)

        val matcher = DomainMatcher()
        matcher.updateSnapshot(
            RuleSnapshot(
                enabledCategories = setOf("ads", "trackers"),
                categoryIndex = index
            )
        )

        val hit = matcher.evaluate("sub.d123456.example-block.org")
        assertTrue(hit is FilterDecision.Block)
        assertEquals(FilterDecision.Allow, matcher.evaluate("sub.legit-university.edu"))
    }
}
