# SafeShield Google Play Store Readiness & Release Guide

> **Note:** Google Play review approval is determined solely by Google Play policy reviewers at submission time; this checklist documents technical and policy alignment implemented in SafeShield.

---

## 1. Google Play `VpnService` Policy Alignment
- **Core Purpose:** SafeShield's primary user-facing purpose is system-wide parental/digital-safety and unwanted-content filtering.
- **Prominent In-App Disclosure:** Onboarding Screen 3 and Settings explicitly explain local `VpnService` operation, what traffic enters TUN (DNS only), and upstream DNS disclosure before VPN permission is requested.
- **No Traffic Monetization or Ad Injection:** SafeShield never injects ads, redirects affiliate links, or sells user network data.
- **No Root Certificates / No HTTPS MITM:** SafeShield operates purely at DNS resolution without installing user CA certificates.

## 2. Foreground Service & Android Target SDK 36 Compliance
- `targetSdk = 36`, `compileSdk = 36`, `minSdk = 24`.
- `SafeShieldVpnService` declares `android:foregroundServiceType="specialUse"` with `<property android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE" android:value="Local DNS-based VPN content filtering service" />` and `<uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE" />`.
- **Play Console Action Required:** In Google Play Console → App Content → Foreground Service Permissions, declare `specialUse` as *"Local on-device DNS content filtering VPN service with persistent user-visible notification and Pause control"* and attach a short screencast showing the VPN toggle and persistent notification.

## 3. Data Safety Form Summary
- **Data collected & sent off device by developer:** None (0 bytes sent to developer servers).
- **Ephemeral/Third-Party disclosure:** Note that selected third-party upstream DNS resolvers receive DNS domain queries for allowed domains.
- **Data encrypted in transit:** HTTPS-only (`networkSecurityConfig` disables cleartext HTTP) for blocklist updates and optional DoH upstream DNS.
- **Data deletion mechanism:** Users can clear all local history in **Settings → Privacy → Clear Activity History** or uninstall the app (`allowBackup="false"`).

## 4. Permission Justifications
| Permission | Purpose |
|---|---|
| `BIND_VPN_SERVICE` | Required by Android to establish the local DNS filtering TUN interface |
| `INTERNET` | Required to forward allowed DNS queries upstream and download HTTPS blocklists |
| `ACCESS_NETWORK_STATE` | Detects Wi-Fi / 4G / 5G transitions and active Private DNS state |
| `FOREGROUND_SERVICE` & `FOREGROUND_SERVICE_SPECIAL_USE` | Keeps local VPN protection alive reliably with a persistent notification |
| `POST_NOTIFICATIONS` | Runtime permission (Android 13+) for protection notification & optional block alerts |
| `USE_BIOMETRIC` | Optional Strict Mode settings unlock via `BiometricPrompt` |
| `RECEIVE_BOOT_COMPLETED` | WorkManager periodic blocklist update rescheduling |

## 5. Release Signing & AAB Generation
1. Generate an upload keystore (never commit `.jks` or `key.properties` to source control):
   ```powershell
   keytool -genkey -v -keystore C:\secure\safeshield-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias safeshield
   ```
2. Create `android/key.properties`:
   ```properties
   storePassword=YOUR_STORE_PASSWORD
   keyPassword=YOUR_KEY_PASSWORD
   keyAlias=safeshield
   storeFile=C:\\secure\\safeshield-upload.jks
   ```
3. Build signed AAB:
   ```powershell
   flutter build appbundle --release
   ```
   Output: `build/app/outputs/bundle/release/app-release.aab` (with R8 minification & resource shrinking enabled).

## 6. Store Listing Draft
- **App Name:** SafeShield: Digital Protection
- **Short Description:** Privacy-first local DNS content blocker, SafeSearch enforcer & Focus mode.
- **Suggested Screenshots:**
  1. Home Dashboard (Protected state, live session timer, Wi-Fi/5G indicator)
  2. Filters Screen (15 customizable categories + Custom Allowlist/Blocklist)
  3. Activity Screen (Real-time blocked DNS statistics & category breakdown)
  4. Focus & Wellbeing (Study/Work/Sleep presets & weekly schedules)
  5. Strict Protection & Privacy Controls (PIN/Biometrics & local-only logging)
