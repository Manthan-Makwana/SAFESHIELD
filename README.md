<div align="center">

# 🛡️ SafeShield

### **On-Device System-Wide DNS Content Blocker & Digital Wellbeing Shield for Android**

*A safer internet starts here — zero remote VPN servers, zero telemetry, zero HTTPS interception.*

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg?style=for-the-badge)](https://www.gnu.org/licenses/gpl-3.0)
[![Platform](https://img.shields.io/badge/Android-API%2024%2B-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://developer.android.com)
[![Flutter](https://img.shields.io/badge/Flutter-3.47%2B-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Kotlin](https://img.shields.io/badge/Kotlin-Native%20VPN-7F52FF?style=for-the-badge&logo=kotlin&logoColor=white)](https://kotlinlang.org)
[![CI](https://img.shields.io/github/actions/workflow/status/Manthan-Makwana/SAFESHIELD/ci.yml?style=for-the-badge&label=CI)](https://github.com/Manthan-Makwana/SAFESHIELD/actions)
[![Releases](https://img.shields.io/github/v/release/Manthan-Makwana/SAFESHIELD?style=for-the-badge&label=Latest%20APK&color=10B981)](https://github.com/Manthan-Makwana/SAFESHIELD/releases)

[Features](#-core-capabilities) • [Architecture](#-how-it-works-zero-remote-vpn) • [In-App GitHub Updater](#-github-backed-in-app-updater--notifications) • [Legal & Privacy](#-privacy-security--compliance) • [Build & Release](#-build-test--release)

</div>

---

## ✨ Why SafeShield?

Most "content blockers" route all of your personal traffic through third-party cloud VPN servers, inspect decrypted browser traffic, inject ads, or upload browsing telemetry. **SafeShield takes the opposite architectural path:**

| Capability | SafeShield Approach | Cloud / Proxy Blockers |
| :--- | :--- | :--- |
| **VPN Tunnel Scope** | **On-device loopback DNS-only TUN** (`10.111.222.2:53`) | Routes full device IP traffic off-device |
| **Traffic Encryption & HTTPS** | Never installs root CAs; never inspects HTTPS/TLS payloads | Often uses TLS MitM or cloud inspection |
| **Speed & Battery** | Normal TCP/UDP/QUIC packets flow natively; zero proxy hop | Extra latency & remote server bandwidth |
| **Telemetry / Ads / Accounts** | **0 analytics SDKs, 0 ad SDKs, 0 login walls** | Accounts, analytics & cloud sync |
| **Browsing History** | Detailed blocked log is **OPT-IN (off by default)** & stays in local SQLite | Server-side logs |
| **Self-Updating OTA** | **GitHub Releases + SHA-256 + APK Signature Verification** | Unverified APK links or store-only |

---

## 🧠 How It Works (Zero-Remote-VPN Architecture)

SafeShield registers an Android `VpnService` loopback interface that captures **DNS queries only** (`IPv4 10.111.222.1/32` → `10.111.222.2:53` and `IPv6 fd11:1111:1111::1/128` → `fd11:1111:1111::2:53`). Every non-DNS connection travels natively at full device speed.

```mermaid
flowchart LR
    A["Android App / Browser"] -->|"DNS Query (UDP / TCP :53)"| B["SafeShieldVpnService (Local TUN)"]
    B --> C["DomainMatcher (On-Device)"]
    C -->|"1. Custom Allowlist"| D["Cache & Upstream DNS"]
    C -->|"2. Custom Blocklist / Focus / Categories"| E["Instant NXDOMAIN / 0.0.0.0"]
    D -->|"User-Chosen Resolver (DoH / UDP)"| F["Cloudflare · CleanBrowsing · AdGuard · Quad9 · Custom"]
    F -->|"DNS Answer"| B
    E -->|"Blocked in <1ms"| A
    B -->|"DNS Answer"| A
```

### Rule Precedence Engine
Every queried domain is evaluated deterministically on-device in strict order:
1. **Custom Allowlist** *(always wins)*
2. **Custom Blocklist** *(permanent or temporary expiring rules, wildcard subdomain support)*
3. **Active Focus Mode / Weekly Schedules** *(Study, Work, Sleep, Custom)*
4. **15 Filtering Categories** *(9 safety defaults + 6 optional distraction filters)*

---

## 🚀 Core Capabilities

### 🛡️ System-Wide DNS Filtering & SafeSearch
- **9 Default Safety Categories:** Adult & Pornography, Explicit Content, Adult Ads, Gambling & Betting, Malicious Websites, Phishing Websites, Scam Websites, Pirated Streaming, Harmful Downloads.
- **6 Optional Focus & Clean-Web Categories:** Social Media, Online Gaming, Dating Websites, Advertisement Networks, Trackers & Telemetry, Distracting Websites.
- **Search & Media Enforcement:** DNS-level SafeSearch VIP mapping for Google (`forcesafesearch.google.com`), Bing (`strict.bing.com`), DuckDuckGo (`safe.duckduckgo.com`), and YouTube Restricted Mode (`restrictmoderate.youtube.com`).
- **Mozilla Canary Protection:** Returns `NXDOMAIN` to `use-application-dns.net` and detects Android System Private DNS (`isPrivateDnsActive`) so filtering stays transparent.

### ⚡ Native Performance & Network Resilience
- Bounded LRU `DnsCache` (up to `2,048` entries, TTL `30s–3,600s`) with instant invalidation on rule updates.
- Supports **IPv4 + IPv6**, **UDP + TCP DNS**, **DNS-over-HTTPS (DoH)**, `VpnService.protect()` + `Network.bindSocket()` loop prevention, and live Wi-Fi ↔ 4G/5G handoff via `ConnectivityManager.NetworkCallback`.
- Auto-updated CRC32-verified blocklists (`BlocklistUpdater` + `BlocklistUpdateWorker`) from **StevenBlack (`MIT`)** and **HaGeZi (`GPL-3.0`)**, with atomic disk swap.

### ⏱️ Focus Mode, Schedules & Strict Protection
- **Focus Presets & Weekly Schedules:** Timed focus sessions and recurring weekday/time rules with live countdowns.
- **Strict Protection Mode (`SecurityManager.kt`):**
  - `PBKDF2-HMAC-SHA256` PIN hashing with 16-byte cryptographic random salt.
  - Optional trusted recovery hint encrypted via **`AndroidKeyStore` AES-256-GCM**.
  - Hardware **`BiometricPrompt`** unlock and Android Always-on VPN setup guidance.

### 📊 Privacy-First Local Analytics & Multi-Language UI
- Tracks daily category counts and VPN uptime locally in private Android SQLite (`allowBackup="false"`).
- Detailed blocked domain log is **disabled by default**, capped at `2,500` rows, auto-pruned (`7 / 30 / 90` days), and exportable via Android SAF.
- Localized in **English (`en`)**, **Español (`es`)**, **Français (`fr`)**, **Deutsch (`de`)**, and **हिन्दी (`hi`)**.

---

## 🔄 GitHub-Backed In-App Updater & Notifications

SafeShield ships a **self-contained, cryptographically verified OTA updater** wired directly to this repository — ideal for direct APK distribution outside app stores:

| Stage | Component | Security & UX Guarantee |
| :--- | :--- | :--- |
| **1. Background & Startup Polling** | `AppUpdateCheckWorker` (every `12h` via `WorkManager`) + launch check | Fetches [`version.json`](https://raw.githubusercontent.com/Manthan-Makwana/SAFESHIELD/main/version.json) strictly over **HTTPS** (`https://` enforced). |
| **2. Real System Notifications** | `AppUpdateNotifier` (`safeshield_updates` channel) | Fires once per new `latestVersionCode` with release notes + **"Update Now"** deep-link action to `/app-updates`, plus an in-app dashboard banner. |
| **3. Per-ABI Slim Downloads** | `AppUpdateManager.downloadVerifyAndInstall` | Automatically picks `arm64-v8a` (~20 MB), `armeabi-v7a` (~18 MB), or `x86_64` (~21 MB) from GitHub Releases with live notification progress. |
| **4. Double Verification** | SHA-256 + `PackageManager` Signing Certs | Rejects any APK whose **SHA-256 digest** or **signing certificate** does not match both `version.json` and the installed app before opening the Android installer. |
| **5. Store-Safe Awareness** | Installer source check | If installed via Google Play (`com.android.vending`), directs updates to Google Play instead of sideloading. |

---

## 🔒 Privacy, Security & Compliance

SafeShield includes an auditable **Legal & Privacy Center** built from a single source of truth across in-app screens, Markdown docs, and ready-to-deploy static HTML pages:

- **34-Section Privacy Policy** & **44-Section Terms & Conditions** (`v2.1`)
- **Prominent Google Play `VpnService` Disclosure & Affirmative Consent Gate** before `VpnService.prepare()`
- **DPDP Act 2023 / DPDP Rules 2025 / GDPR / COPPA Readiness:** Versioned consent ledger (`consent_records` SQLite table), unbundled opt-in logging with one-tap withdrawal, and Grievance Officer disclosures
- Full audit package & Data Safety matrix: [`docs/LEGAL_AND_COMPLIANCE_PACKAGE.md`](docs/LEGAL_AND_COMPLIANCE_PACKAGE.md)
- Static zero-cookie web pages: [`docs/website_legal/`](docs/website_legal/)

---

## 🗂️ Project Structure

```text
SAFESHIELD/
├── android/app/src/main/kotlin/com/safeshield/safeshield/
│   ├── MainActivity.kt                  # MethodChannel / EventChannel / SAF & deep-link bridge
│   ├── vpn/                             # SafeShieldVpnService, VpnStateBus
│   ├── net/                             # IpPacket, DnsPacket, DnsCache, UpstreamDnsClient
│   ├── filter/                          # DomainMatcher, DomainNormalizer
│   ├── security/                        # SecurityManager (PBKDF2 + AndroidKeyStore + Biometrics)
│   ├── update/                          # AppUpdateManager, AppUpdateNotifier (GitHub OTA + SHA-256)
│   ├── data/                            # BlocklistUpdater, NativeDatabase
│   └── worker/                          # BlocklistUpdateWorker, AppUpdateCheckWorker
├── lib/
│   ├── core/constants/                  # LegalConfig, legal_* sections, categories, DNS providers
│   ├── core/l10n/                       # 5-language localizations (en, es, fr, de, hi)
│   ├── data/                            # SQLite AppDatabase (v3), VpnBridge
│   ├── domain/models/                   # Settings, filters, focus, VPN, app update models
│   └── presentation/                    # Riverpod state, GoRouter, Material 3 screens & widgets
├── test/                                # Flutter unit, DB migration & widget integration tests
├── android/app/src/test/                # Kotlin unit, DNS packet & 250k-domain matcher tests
├── tool/                                # generate_legal_outputs.dart, generate_version_manifest.dart
├── docs/                                # Architecture, Privacy, Terms, Compliance & website HTML
└── version.json                         # Live GitHub OTA manifest read by SafeShield clients
```

---

## 🛠️ Build, Test & Release

### Prerequisites
- **Flutter** `3.47.x+` / **Dart** `3.13.x+`
- **Android SDK** (`minSdk 24`, `compileSdk 36`, `targetSdk 36`)
- **JDK 17** or **JDK 21**

### Local Verification
```powershell
flutter pub get
flutter analyze --no-pub
flutter test --no-pub

cd android
.\gradlew.bat testDebugUnitTest --no-daemon
```

### Build Slim Split-ABI Release APKs (~18–21 MB)
```powershell
flutter build apk --release --split-per-abi --no-pub
```

### Publish a New Global OTA Update via GitHub
1. Bump `version` in [`pubspec.yaml`](pubspec.yaml) (e.g. `1.1.0+2`).
2. Build signed split-ABI release APKs:
   ```powershell
   flutter build apk --release --split-per-abi --no-pub
   ```
3. Generate `version.json` with exact SHA-256 hashes:
   ```powershell
   dart run tool/generate_version_manifest.dart --notes "What changed in v1.1.0"
   ```
4. Upload `build/app/outputs/flutter-apk/app-*-release.apk` to a GitHub Release tagged `v1.1.0`, then commit & push `version.json` to `main`. Every installed SafeShield device picks it up automatically!

> **Google Play Note:** Before generating a `.aab` for Google Play (`flutter build appbundle --release`), remove `<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />` from [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) per Play Store policy.

---

## ⚠️ Known Technical Limitations

1. **Android Private DNS (DoT) & Browser DoH:** If system Private DNS uses a custom hostname or a browser enables internal DoH, queries bypass local port-53 VPN filtering (SafeShield detects active system Private DNS and alerts the user, and blocks Mozilla's `use-application-dns.net` canary).
2. **In-App Encrypted Feeds:** DNS filtering operates on domain names, not individual content posts inside encrypted multi-purpose social or messaging apps.
3. **Direct IP & External VPNs:** Raw IP literals without DNS resolution bypass DNS filters, and Android permits only one active `VpnService` at a time.
4. **Auto-Start on Reboot:** Enable **Always-on VPN** in Android System Settings for automatic protection after device restart.

---

## 🤝 Contributing & Security

- **Contributions:** Open a pull request or issue in [`Manthan-Makwana/SAFESHIELD`](https://github.com/Manthan-Makwana/SAFESHIELD). All PRs run Flutter analysis, Flutter tests, and Kotlin unit tests via GitHub Actions.
- **Security Vulnerabilities:** Please report security bugs responsibly as outlined in our Security & Vulnerability Disclosure Policy inside the app (**Settings → Legal & Privacy Center → Security Policy**).

---

## 📄 License

SafeShield is free, open-source software licensed under the **GNU General Public License v3.0 (`GPL-3.0`)**.

- Upstream blocklist attributions: **StevenBlack/hosts** (`MIT`), **HaGeZi DNS Blocklists** (`GPL-3.0`)
- Runtime stack: **Flutter & Dart** (`BSD-3-Clause`), **AndroidX** (`Apache-2.0`)
