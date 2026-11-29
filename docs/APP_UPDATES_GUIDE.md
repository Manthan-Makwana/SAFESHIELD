# SafeShield Inbuilt Application Updater Guide

SafeShield includes an end-to-end, cryptographically verified inbuilt updater for global APK distribution (`AppUpdateManager.kt` + `AppUpdateCheckWorker.kt` + `AppUpdatesScreen`).

## How Global Users Receive Update Notifications & Install Updates

1. **Background Detection (`AppUpdateCheckWorker`)**:
   - Runs every **12 hours** via Android `WorkManager` when the device has an internet connection.
   - Fetches your HTTPS `version.json` manifest.
   - If `latestVersionCode > installedVersionCode`, posts a notification on the `safeshield_updates` channel (`"SafeShield vX.Y.Z Available"`). Tapping the notification opens SafeShield directly to **Software Updates** (`/app-updates`).
2. **In-App Banner (`HomeDashboardScreen`)**:
   - On launch, SafeShield performs a non-blocking update check and shows an update banner at the top of the Home Dashboard whenever a newer version is available.
3. **Zero-Tampering Security Checks**:
   - **HTTPS-Only**: Manifest URLs and APK download URLs must use `https://`.
   - **Per-ABI Selection**: Automatically picks `arm64-v8a`, `armeabi-v7a`, or `x86_64` from `abiUrls` to keep downloads ~18–21 MB.
   - **SHA-256 Digest Verification**: Every downloaded APK is hashed on-device and rejected if it does not match the manifest's `sha256` / `abiSha256`.
   - **Signing Certificate Verification**: Android verifies the downloaded APK's signing certificate matches the installed SafeShield APK before launching Android's package installer.
   - **Google Play Store Awareness**: If an installation originated from Google Play (`com.android.vending`), SafeShield directs the user to Google Play instead of sideloading an APK.

---

## Step-by-Step: Publishing a New Release Worldwide (Free via GitHub)

1. Increment `version` in `pubspec.yaml`, for example:
   ```yaml
   version: 1.1.0+2
   ```
2. Build your signed split-per-ABI release APKs:
   ```powershell
   flutter build apk --release --split-per-abi
   ```
3. Compute SHA-256 hashes on Windows:
   ```powershell
   Get-FileHash build\app\outputs\flutter-apk\app-*-release.apk -Algorithm SHA256
   ```
4. Generate `version.json` with exact SHA-256 checksums for all three ABI APKs in one command:
   ```powershell
   dart run tool/generate_version_manifest.dart --notes "Faster DNS caching and updated blocklists."
   ```
5. Upload the 3 split APKs (`build/app/outputs/flutter-apk/app-*-release.apk`) to a GitHub Release tagged `v1.1.0` on `https://github.com/Manthan-Makwana/SAFESHIELD`, and commit & push the updated `version.json` to `main`.
6. SafeShield already points `DEFAULT_MANIFEST_URL` in `AppUpdateManager.kt` to `https://raw.githubusercontent.com/Manthan-Makwana/SAFESHIELD/main/version.json`, so installed devices worldwide automatically receive the update notification and banner.

> **Google Play Store Note:** Before uploading an AAB to Google Play, remove `<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />` from `android/app/src/main/AndroidManifest.xml`, because Google Play policy reserves self-update APK installation permissions for store/enterprise apps.
