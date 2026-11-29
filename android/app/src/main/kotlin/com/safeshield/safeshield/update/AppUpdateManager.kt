package com.safeshield.safeshield.update

import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import org.json.JSONObject
import java.io.BufferedInputStream
import java.io.BufferedReader
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.InputStreamReader
import java.net.URL
import java.security.MessageDigest
import java.util.Locale
import javax.net.ssl.HttpsURLConnection

data class UpdateManifest(
    val latestVersionCode: Long,
    val latestVersionName: String,
    val apkUrl: String,
    val sha256: String,
    val selectedAbi: String,
    val releaseNotes: String,
    val mandatory: Boolean,
    val publishedAt: String
)

data class UpdateCheckResult(
    val success: Boolean,
    val updateAvailable: Boolean,
    val currentVersionCode: Long,
    val currentVersionName: String,
    val manifest: UpdateManifest?,
    val errorMessage: String?
)

data class UpdateDownloadResult(
    val success: Boolean,
    val needsInstallPermission: Boolean,
    val installerLaunched: Boolean,
    val message: String
)

/**
 * Secure in-app updater for direct APK distribution.
 *
 * Security invariants:
 *  - Enforces HTTPS-only for both update manifest and APK download URLs.
 *  - Selects ABI-specific APK URL when provided (`arm64-v8a`, `armeabi-v7a`, `x86_64`).
 *  - Verifies SHA-256 digest of the downloaded APK against manifest `sha256`.
 *  - Verifies the downloaded APK's signing certificate matches the currently installed app.
 */
class AppUpdateManager(private val context: Context) {

    private val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    private val updatesDir = File(context.cacheDir, "updates").apply { mkdirs() }

    fun getSavedManifestUrl(): String {
        val saved = prefs.getString(KEY_MANIFEST_URL, null)?.trim()
        return if (saved.isNullOrEmpty()) DEFAULT_MANIFEST_URL else saved
    }

    fun saveUpdateConfig(manifestUrl: String, autoCheck: Boolean) {
        prefs.edit()
            .putString(KEY_MANIFEST_URL, manifestUrl.trim())
            .putBoolean(KEY_AUTO_CHECK, autoCheck)
            .apply()
    }

    fun isAutoCheckEnabled(): Boolean = prefs.getBoolean(KEY_AUTO_CHECK, true)

    fun getLastNotifiedVersionCode(): Long = prefs.getLong(KEY_LAST_NOTIFIED_VERSION, 0L)

    fun setLastNotifiedVersionCode(code: Long) {
        prefs.edit().putLong(KEY_LAST_NOTIFIED_VERSION, code).apply()
    }

    fun getLastCheckedMs(): Long = prefs.getLong(KEY_LAST_CHECKED_MS, 0L)

    fun getInstalledVersion(): Pair<Long, String> {
        val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.packageManager.getPackageInfo(
                context.packageName,
                PackageManager.PackageInfoFlags.of(0)
            )
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.getPackageInfo(context.packageName, 0)
        }
        val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            pkgInfo.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            pkgInfo.versionCode.toLong()
        }
        return code to (pkgInfo.versionName ?: "1.0.0")
    }

    fun getInstallSource(): Map<String, Any?> {
        val installer = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                context.packageManager.getInstallSourceInfo(context.packageName).installingPackageName
            } else {
                @Suppress("DEPRECATION")
                context.packageManager.getInstallerPackageName(context.packageName)
            }
        } catch (_: Exception) {
            null
        }
        val isPlayStore = installer == "com.android.vending"
        return mapOf(
            "installerPackage" to installer,
            "isPlayStore" to isPlayStore,
            "primaryAbi" to (Build.SUPPORTED_ABIS.firstOrNull() ?: "arm64-v8a")
        )
    }

    fun canRequestPackageInstalls(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    fun openInstallPermissionSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${context.packageName}")
            ).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            }
            runCatching { context.startActivity(intent) }
        }
    }

    fun openUrlExternally(url: String) {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        runCatching { context.startActivity(intent) }
    }

    fun checkForUpdate(manifestUrlRaw: String, notifyIfNewer: Boolean = true): UpdateCheckResult {
        val (currentCode, currentName) = getInstalledVersion()
        val urlStr = manifestUrlRaw.trim().ifEmpty { DEFAULT_MANIFEST_URL }
        if (urlStr.isEmpty()) {
            return UpdateCheckResult(
                success = false,
                updateAvailable = false,
                currentVersionCode = currentCode,
                currentVersionName = currentName,
                manifest = null,
                errorMessage = "Update manifest URL is not configured yet."
            )
        }

        return try {
            val url = URL(urlStr)
            if (!url.protocol.equals("https", ignoreCase = true)) {
                throw SecurityException("Only HTTPS update manifest URLs are permitted.")
            }

            val conn = (url.openConnection() as HttpsURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 8000
                readTimeout = 10000
                setRequestProperty("Accept", "application/json")
                setRequestProperty("User-Agent", "SafeShield-Android/$currentName")
            }

            val body = try {
                val code = conn.responseCode
                if (code !in 200..299) {
                    throw IllegalStateException("Update server returned HTTP $code")
                }
                BufferedReader(InputStreamReader(conn.inputStream)).use { it.readText() }
            } finally {
                conn.disconnect()
            }

            val manifest = parseManifestJson(body, Build.SUPPORTED_ABIS.toList())
            prefs.edit().putLong(KEY_LAST_CHECKED_MS, System.currentTimeMillis()).apply()
            val updateAvailable = manifest.latestVersionCode > currentCode

            if (notifyIfNewer &&
                updateAvailable &&
                manifest.latestVersionCode > getLastNotifiedVersionCode()
            ) {
                AppUpdateNotifier.showUpdateAvailable(
                    context = context,
                    versionName = manifest.latestVersionName,
                    releaseNotes = manifest.releaseNotes,
                    mandatory = manifest.mandatory
                )
                setLastNotifiedVersionCode(manifest.latestVersionCode)
            }

            UpdateCheckResult(
                success = true,
                updateAvailable = updateAvailable,
                currentVersionCode = currentCode,
                currentVersionName = currentName,
                manifest = manifest,
                errorMessage = null
            )
        } catch (e: Exception) {
            UpdateCheckResult(
                success = false,
                updateAvailable = false,
                currentVersionCode = currentCode,
                currentVersionName = currentName,
                manifest = null,
                errorMessage = e.message ?: "Failed to check for updates."
            )
        }
    }

    fun downloadVerifyAndInstall(
        apkUrlRaw: String,
        expectedSha256Raw: String,
        onProgress: (Int) -> Unit
    ): UpdateDownloadResult {
        val apkUrl = apkUrlRaw.trim()
        val expectedSha256 = expectedSha256Raw.trim().lowercase(Locale.ROOT)
        if (apkUrl.isEmpty()) {
            return UpdateDownloadResult(
                success = false,
                needsInstallPermission = false,
                installerLaunched = false,
                message = "Missing APK download URL in update manifest."
            )
        }
        if (expectedSha256.length != 64 || !expectedSha256.all { it in '0'..'9' || it in 'a'..'f' }) {
            return UpdateDownloadResult(
                success = false,
                needsInstallPermission = false,
                installerLaunched = false,
                message = "Update manifest must include a valid 64-character SHA-256 checksum."
            )
        }

        // Clean up any stale partial APKs first
        updatesDir.listFiles()?.forEach { it.delete() }

        val partFile = File(updatesDir, "safeshield_update.apk.part")
        val finalApk = File(updatesDir, "safeshield_update.apk")

        try {
            AppUpdateNotifier.showDownloadProgress(context, 0)
            val url = URL(apkUrl)
            if (!url.protocol.equals("https", ignoreCase = true)) {
                throw SecurityException("Only HTTPS APK downloads are permitted.")
            }

            val conn = (url.openConnection() as HttpsURLConnection).apply {
                requestMethod = "GET"
                instanceFollowRedirects = true
                connectTimeout = 10_000
                readTimeout = 30_000
                setRequestProperty("User-Agent", "SafeShield-Android/Updater")
            }

            try {
                val code = conn.responseCode
                if (code !in 200..299) {
                    throw IllegalStateException("APK download failed with HTTP $code")
                }
                val totalBytes = conn.contentLengthLong
                val digest = MessageDigest.getInstance("SHA-256")
                var downloaded = 0L
                var lastPct = -1
                var lastNotifiedPct = -5

                BufferedInputStream(conn.inputStream).use { input ->
                    FileOutputStream(partFile).use { output ->
                        val buffer = ByteArray(16_384)
                        var read: Int
                        while (input.read(buffer).also { read = it } != -1) {
                            output.write(buffer, 0, read)
                            digest.update(buffer, 0, read)
                            downloaded += read
                            if (totalBytes > 0) {
                                val pct = ((downloaded * 100L) / totalBytes).toInt().coerceIn(0, 100)
                                if (pct != lastPct) {
                                    lastPct = pct
                                    onProgress(pct)
                                    if (pct == 100 || pct - lastNotifiedPct >= 5) {
                                        lastNotifiedPct = pct
                                        AppUpdateNotifier.showDownloadProgress(context, pct)
                                    }
                                }
                            }
                        }
                        output.flush()
                    }
                }

                val actualSha256 = digest.digest().joinToString("") { "%02x".format(it) }
                if (actualSha256 != expectedSha256) {
                    partFile.delete()
                    val msg = "SHA-256 verification failed. The downloaded APK may be corrupted or tampered."
                    AppUpdateNotifier.showDownloadFailed(context, msg)
                    return UpdateDownloadResult(
                        success = false,
                        needsInstallPermission = false,
                        installerLaunched = false,
                        message = msg
                    )
                }
            } finally {
                conn.disconnect()
            }

            if (!partFile.renameTo(finalApk)) {
                partFile.copyTo(finalApk, overwrite = true)
                partFile.delete()
            }

            if (!verifyApkSigningMatchesInstalled(finalApk)) {
                finalApk.delete()
                val msg = "Signing certificate mismatch! Update rejected for your security."
                AppUpdateNotifier.showDownloadFailed(context, msg)
                return UpdateDownloadResult(
                    success = false,
                    needsInstallPermission = false,
                    installerLaunched = false,
                    message = msg
                )
            }

            if (!canRequestPackageInstalls()) {
                AppUpdateNotifier.showInstallPermissionRequired(context)
                return UpdateDownloadResult(
                    success = true,
                    needsInstallPermission = true,
                    installerLaunched = false,
                    message = "Update verified. Allow SafeShield to install updates in Android settings, then tap Install."
                )
            }

            AppUpdateNotifier.dismissDownloadNotification(context)
            launchInstaller(finalApk)
            return UpdateDownloadResult(
                success = true,
                needsInstallPermission = false,
                installerLaunched = true,
                message = "Update verified and installer launched."
            )
        } catch (e: Exception) {
            partFile.delete()
            finalApk.delete()
            val msg = e.message ?: "Failed to download update."
            AppUpdateNotifier.showDownloadFailed(context, msg)
            return UpdateDownloadResult(
                success = false,
                needsInstallPermission = false,
                installerLaunched = false,
                message = msg
            )
        }
    }

    fun launchPendingDownloadedInstaller(): Boolean {
        val finalApk = File(updatesDir, "safeshield_update.apk")
        if (!finalApk.exists() || !canRequestPackageInstalls()) return false
        if (!verifyApkSigningMatchesInstalled(finalApk)) {
            finalApk.delete()
            return false
        }
        AppUpdateNotifier.dismissDownloadNotification(context)
        launchInstaller(finalApk)
        return true
    }

    private fun launchInstaller(apkFile: File) {
        val uri = FileProvider.getUriForFile(
            context,
            "${context.packageName}.fileprovider",
            apkFile
        )
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    private fun verifyApkSigningMatchesInstalled(apkFile: File): Boolean {
        return try {
            val pm = context.packageManager
            val installedSigs = getPackageSignatures(pm, context.packageName)
            val archiveSigs = getArchiveSignatures(pm, apkFile.absolutePath)
            if (installedSigs.isEmpty() || archiveSigs.isEmpty()) return false

            val installedSet = installedSigs.map { sha256OfBytes(it.toByteArray()) }.toSet()
            val archiveSet = archiveSigs.map { sha256OfBytes(it.toByteArray()) }.toSet()
            installedSet.any { archiveSet.contains(it) }
        } catch (_: Exception) {
            false
        }
    }

    private fun getPackageSignatures(pm: PackageManager, pkg: String): Array<Signature> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val info = pm.getPackageInfo(pkg, PackageManager.GET_SIGNING_CERTIFICATES)
            info.signingInfo?.apkContentsSigners ?: emptyArray()
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageInfo(pkg, PackageManager.GET_SIGNATURES).signatures ?: emptyArray()
        }
    }

    private fun getArchiveSignatures(pm: PackageManager, apkPath: String): Array<Signature> {
        val info: PackageInfo? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            pm.getPackageArchiveInfo(apkPath, PackageManager.GET_SIGNING_CERTIFICATES)
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageArchiveInfo(apkPath, PackageManager.GET_SIGNATURES)
        }
        if (info == null) return emptyArray()
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.signingInfo?.apkContentsSigners ?: emptyArray()
        } else {
            @Suppress("DEPRECATION")
            info.signatures ?: emptyArray()
        }
    }

    private fun sha256OfBytes(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        return digest.joinToString("") { "%02x".format(it) }
    }

    companion object {
        private const val PREFS_NAME = "safeshield_updater_prefs"
        private const val KEY_MANIFEST_URL = "update_manifest_url"
        private const val KEY_AUTO_CHECK = "auto_check_updates"
        private const val KEY_LAST_NOTIFIED_VERSION = "last_notified_version_code"
        private const val KEY_LAST_CHECKED_MS = "last_checked_ms"

        /**
         * Official GitHub HTTPS `version.json` manifest URL for global OTA updates.
         */
        const val DEFAULT_MANIFEST_URL =
            "https://raw.githubusercontent.com/Manthan-Makwana/SAFESHIELD/main/version.json"

        fun parseManifestJson(rawJson: String, supportedAbis: List<String>): UpdateManifest {
            val root = JSONObject(rawJson)
            val versionCode = root.getLong("latestVersionCode")
            val versionName = root.getString("latestVersionName")
            val releaseNotes = root.optString("releaseNotes", "")
            val mandatory = root.optBoolean("mandatory", false)
            val publishedAt = root.optString("publishedAt", "")

            val abiUrls = root.optJSONObject("abiUrls")
            val abiSha = root.optJSONObject("abiSha256")

            var chosenAbi = "universal"
            var chosenUrl = root.optString("apkUrl", "")
            var chosenSha = root.optString("sha256", "")

            if (abiUrls != null) {
                for (abi in supportedAbis) {
                    val candidate = abiUrls.optString(abi, "")
                    if (candidate.isNotBlank()) {
                        chosenAbi = abi
                        chosenUrl = candidate
                        val abiSpecificSha = abiSha?.optString(abi, "") ?: ""
                        if (abiSpecificSha.isNotBlank()) {
                            chosenSha = abiSpecificSha
                        }
                        break
                    }
                }
            }

            if (chosenUrl.isBlank()) {
                throw IllegalArgumentException("Update manifest does not contain an APK URL for this device.")
            }

            return UpdateManifest(
                latestVersionCode = versionCode,
                latestVersionName = versionName,
                apkUrl = chosenUrl,
                sha256 = chosenSha,
                selectedAbi = chosenAbi,
                releaseNotes = releaseNotes,
                mandatory = mandatory,
                publishedAt = publishedAt
            )
        }
    }
}
