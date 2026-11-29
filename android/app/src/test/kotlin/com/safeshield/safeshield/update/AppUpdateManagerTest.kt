package com.safeshield.safeshield.update

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class AppUpdateManagerTest {

    @Test
    fun parseManifestSelectsMatchingAbiUrlAndSha256() {
        val json = """
            {
              "latestVersionCode": 5,
              "latestVersionName": "1.2.0",
              "releaseNotes": "Faster DNS caching and updated blocklists.",
              "mandatory": true,
              "publishedAt": "2026-12-01T10:00:00Z",
              "apkUrl": "https://example.com/universal.apk",
              "sha256": "${"a".repeat(64)}",
              "abiUrls": {
                "arm64-v8a": "https://example.com/arm64.apk",
                "armeabi-v7a": "https://example.com/armv7.apk"
              },
              "abiSha256": {
                "arm64-v8a": "${"b".repeat(64)}",
                "armeabi-v7a": "${"c".repeat(64)}"
              }
            }
        """.trimIndent()

        val manifest = AppUpdateManager.parseManifestJson(json, listOf("arm64-v8a", "armeabi-v7a"))
        assertEquals(5L, manifest.latestVersionCode)
        assertEquals("1.2.0", manifest.latestVersionName)
        assertEquals("arm64-v8a", manifest.selectedAbi)
        assertEquals("https://example.com/arm64.apk", manifest.apkUrl)
        assertEquals("b".repeat(64), manifest.sha256)
        assertTrue(manifest.mandatory)
    }

    @Test
    fun parseManifestFallsBackToUniversalApkUrl() {
        val json = """
            {
              "latestVersionCode": 2,
              "latestVersionName": "1.0.1",
              "apkUrl": "https://example.com/safeshield.apk",
              "sha256": "${"d".repeat(64)}"
            }
        """.trimIndent()

        val manifest = AppUpdateManager.parseManifestJson(json, listOf("x86_64"))
        assertEquals("universal", manifest.selectedAbi)
        assertEquals("https://example.com/safeshield.apk", manifest.apkUrl)
    }

    @Test
    fun defaultManifestPointsToOfficialGitHubRepo() {
        assertEquals(
            "https://raw.githubusercontent.com/Manthan-Makwana/SAFESHIELD/main/version.json",
            AppUpdateManager.DEFAULT_MANIFEST_URL
        )
    }
}
