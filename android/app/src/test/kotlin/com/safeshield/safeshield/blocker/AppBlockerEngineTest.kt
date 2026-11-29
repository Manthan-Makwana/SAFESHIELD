package com.safeshield.safeshield.blocker

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

class AppBlockerEngineTest {

    private val excluded = setOf(
        "com.safeshield.safeshield",
        "com.android.settings",
        "com.android.systemui"
    )

    @Test
    fun resolvesAlwaysBlockedAppWhenFocusIsOff() {
        val rules = listOf(
            NativeAppBlockRule(
                packageName = "com.google.android.youtube",
                appName = "YouTube",
                scope = "always",
                blockLaunch = true,
                blockNetwork = true,
                enabled = true
            )
        )

        val matched = AppBlockerEngine.resolveBlockedRule(
            packageName = "com.google.android.youtube",
            rules = rules,
            focusActive = false,
            excludedPackages = excluded
        )

        assertNotNull(matched)
        assertEquals("YouTube", matched?.appName)
    }

    @Test
    fun focusOnlyAppRespectsFocusState() {
        val rules = listOf(
            NativeAppBlockRule(
                packageName = "com.instagram.android",
                appName = "Instagram",
                scope = "focus_only",
                blockLaunch = true,
                blockNetwork = true,
                enabled = true
            )
        )

        val whenFocusOff = AppBlockerEngine.resolveBlockedRule(
            packageName = "com.instagram.android",
            rules = rules,
            focusActive = false,
            excludedPackages = excluded
        )
        assertNull(whenFocusOff)

        val whenFocusOn = AppBlockerEngine.resolveBlockedRule(
            packageName = "com.instagram.android",
            rules = rules,
            focusActive = true,
            excludedPackages = excluded
        )
        assertNotNull(whenFocusOn)
        assertEquals("focus_only", whenFocusOn?.scope)
    }

    @Test
    fun neverBlocksProtectedSystemOrSelfPackages() {
        val rules = listOf(
            NativeAppBlockRule(
                packageName = "com.safeshield.safeshield",
                appName = "SafeShield",
                scope = "always",
                blockLaunch = true,
                blockNetwork = false,
                enabled = true
            ),
            NativeAppBlockRule(
                packageName = "com.android.settings",
                appName = "Settings",
                scope = "always",
                blockLaunch = true,
                blockNetwork = false,
                enabled = true
            )
        )

        assertNull(AppBlockerEngine.resolveBlockedRule("com.safeshield.safeshield", rules, true, excluded))
        assertNull(AppBlockerEngine.resolveBlockedRule("com.android.settings", rules, true, excluded))
    }

    @Test
    fun disabledOrNetworkOnlyRulesDoNotTriggerLaunchLock() {
        val rules = listOf(
            NativeAppBlockRule(
                packageName = "com.reddit.frontpage",
                appName = "Reddit",
                scope = "always",
                blockLaunch = false,
                blockNetwork = true,
                enabled = true
            ),
            NativeAppBlockRule(
                packageName = "com.twitter.android",
                appName = "X",
                scope = "always",
                blockLaunch = true,
                blockNetwork = true,
                enabled = false
            )
        )

        assertNull(AppBlockerEngine.resolveBlockedRule("com.reddit.frontpage", rules, true, excluded))
        assertNull(AppBlockerEngine.resolveBlockedRule("com.twitter.android", rules, true, excluded))
    }
}
