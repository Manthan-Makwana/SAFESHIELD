# SafeShield Legal Documentation, Compliance Audit & Google Play Matrix

**Document Status:** Professional Compliance Draft (Requires Verified Developer Entity Details & Legal Counsel Review Before Public Release)  
**Verification Date:** November 29, 2026  
**Application:** `SafeShield` (`com.safeshield.safeshield`)

---

## 1. Internal Data-Processing Inventory (Verified From Source Code)

| Component / File | Data Handled | Storage Location | External Transmission | Retention |
|---|---|---|---|---|
| `SafeShieldVpnService.kt`, `IpPacket.kt`, `DnsPacket.kt` | Outgoing DNS queries (domain name, QTYPE, QCLASS, transaction ID) to `10.111.222.2:53` / `fd11:1111:1111::2:53` | Ephemeral RAM only | Blocked: none (`NXDOMAIN`/`0.0.0.0`). Allowed: queried domain + client IP sent to selected Upstream DNS | Packet buffer discarded immediately after response |
| `DnsCache.kt` | `(domain, qType, providerKey)` -> DNS response bytes | Ephemeral RAM (`LinkedHashMap`, max 2,048) | None | 30–3,600s TTL; cleared on rule changes or VPN stop |
| `SafeShieldVpnService.kt` (`NetworkCallback`) | Network type label (`Wi-Fi`, `Mobile 5G/4G`, `Offline`), `isPrivateDnsActive`, `privateDnsServerName` | RAM + UI `EventChannel` | None | Ephemeral |
| `NativeDatabase.kt` (`safeshield_native.db`) | `daily_category_stats`, `vpn_sessions`, `blocklist_meta`, `custom_rules_mirror`, optional `blocked_events` (OFF by default) | Private Android SQLite (`allowBackup="false"`) | None | Configurable 7 / 30 / 90 days (`blocked_events` capped at 2,500) |
| `app_database.dart` (`safeshield_app.db` v3) | `settings`, `category_preferences`, `custom_rules`, `focus_schedules`, `focus_session`, `false_positive_reports`, `consent_records` | Private Android SQLite (`allowBackup="false"`) | None | Until edited, reset, or app uninstalled |
| `SecurityManager.kt` | PBKDF2-HMAC-SHA256 PIN hash + 16-byte salt + optional trusted hint sealed via `AndroidKeyStore` AES-256-GCM | Private `SharedPreferences` + Android Keystore | None | Until Strict Mode disabled / recovered / uninstalled |
| `BlocklistUpdater.kt` | HTTPS GET requests for static domain lists | `filesDir/blocklists/*.bin.gz` (CRC32-verified) | `raw.githubusercontent.com` (no user browsing data sent) | Retained until next valid atomic swap |
| `AppUpdateManager.kt` | Optional user-configured HTTPS `version.json` + APK download (dormant while `updateManifestUrl` is empty) | `cacheDir/updates/*.apk` | Only to user-configured HTTPS update host | Cleared before next download |
| `UpstreamDnsClient.kt` | Allowed DNS queries | N/A | User-chosen DNS provider (`1.1.1.3`, `185.228.168.168`, `94.140.14.15`, `1.1.1.1`, `9.9.9.9`, or Custom IP) | Subject to chosen DNS provider policy |
| Analytics / Ads / Crash SDKs / Accounts / Payments | **None present in codebase** | N/A | None | N/A |

---

## 2. Legal & Competitor Research Record (Verified November 29, 2026)

### A. Regulatory & Platform Sources Researched
1. **Google Play `VpnService` Policy & User Data / Data Safety Policies** (`support.google.com/googleplay/android-developer/answer/12564964`, `.../answer/10144311`, `.../answer/10787469`): Requires VPN core purpose or approved safety/parental exception, prominent disclosure + affirmative consent prior to `VpnService.prepare()`, no ad-monetization traffic manipulation, accurate Data Safety declarations matching SDKs/code, and `specialUse` foreground service justification on Android 14+.
2. **India Digital Personal Data Protection Act, 2023 & DPDP Rules, 2025** (MeitY Gazette / PIB notification November 13/14, 2025): Phased rollout — Phase 1 Nov 13, 2025 (DPBI setup); Phase 2 Nov 13, 2026 (Consent Manager provisions); Phase 3 May 13, 2027 (full Data Fiduciary notice, affirmative unbundled consent, withdrawal, Grievance Officer + DPBI escalation, under-18 child protections).
3. **India Information Technology Act, 2000, SPDI Rules & CERT-In Directions**: Mandates Grievance Officer disclosures; CERT-In VPN logging directions target commercial remote-server VPN tunnel providers, whereas SafeShield is an on-device local DNS filter with no remote VPN servers or accounts (flagged for counsel confirmation).
4. **India Consumer Protection Act, 2019**: Prohibits misleading claims (e.g., claiming "100% blocking" or hiding external DNS forwarding); mandates preserving statutory consumer remedies.
5. **EU/UK GDPR & US COPPA**: Extraterritorial transparency, unbundled opt-in consent, data minimization, export/erasure rights, and under-13 parental responsibility clarity.
6. **Third-Party DNS Providers Verified URLs**:
   - Cloudflare: `https://www.cloudflare.com/privacypolicy/`, `https://www.cloudflare.com/terms/`, `https://developers.cloudflare.com/1.1.1.1/privacy/public-dns-resolver/`
   - CleanBrowsing: `https://cleanbrowsing.org/privacy`, `https://cleanbrowsing.org/terms`
   - AdGuard DNS: `https://adguard-dns.io/en/privacy.html`, `https://adguard-dns.io/en/eula.html`
   - Quad9: `https://quad9.net/privacy/policy/`, `https://quad9.net/privacy/compliance/`
7. **Competitor Reference Patterns Reviewed**: AdGuard, NextDNS, CleanBrowsing, Cloudflare WARP, BlockSite, Qustodio, Google Family Link, NordVPN, Proton VPN (structure reviewed for clear separation of DNS vs. full-tunnel routing, upstream disclosures, and non-medical/non-guarantee disclaimers; zero text copied).

---

## 3. Section 13 Applicability Determination

| Document | Applicable? | Reason Based on Source Code |
|---|---|---|
| Privacy Policy | **Yes** | Processes DNS queries, network metadata, local stats & external DNS lookups |
| Terms & Conditions | **Yes** | Software license, limitations, user duties, liability & jurisdiction |
| VPN Usage & Network Filtering Disclosure | **Yes** | Uses `android.net.VpnService` (Google Play prominent disclosure requirement) |
| Acceptable Use Policy | **Yes** | Prevents covert surveillance / misuse of parental/strict controls |
| Content Filtering & Protection Disclaimer | **Yes** | Honest scope on DoT/DoH, in-app media, direct IP, non-medical/non-parental-replacement |
| Data Retention & Deletion Policy | **Yes** | Local SQLite retention (7/30/90 days), 2,500-event cap, SAF export & one-tap clear |
| Children's Privacy & Parental Consent Policy | **Yes** | Family/parental safety use case; clarifies general-audience status + guardian duty |
| Third-Party Services & DNS Disclosure | **Yes** | Cloudflare, CleanBrowsing, AdGuard, Quad9, StevenBlack (MIT), HaGeZi (GPL-3.0) |
| Security & Vulnerability Disclosure Policy | **Yes** | Documents Keystore/PBKDF2/SHA-256 controls & responsible reporting |
| Open-Source Software Licenses & Attribution | **Yes** | MIT, BSD-3-Clause, Apache-2.0, GPL-3.0 notices |
| Cookie Policy | **Omitted (Not Applicable)** | App has no webview cookies; static HTML legal pages set zero cookies (covered in Privacy Policy §27) |
| Subscription / Refund / Payment Policies | **Omitted (Not Applicable)** | App is free with zero in-app purchases or billing |
| Account Deletion Policy | **Omitted (Not Applicable)** | App has zero user accounts or registration |
| Advertising & Tracking Disclosure | **Omitted (Not Applicable)** | App bundles zero advertising or tracking SDKs |

---

## 4. Google Play Data Safety & Policy Declaration Guide

- **Does your app collect or share any of the required user data types?**
  - **Developer servers:** Zero data collected (`0` bytes).
  - **Important Data Safety check:** Because permitted DNS queries (domain names + device IP) are sent to the user's selected **third-party DNS provider** (Cloudflare, CleanBrowsing, AdGuard, Quad9, or Custom DNS) to perform core DNS resolution, review Google Play's *"App functionality / Ephemeral"* rules carefully: standard DNS resolution routed to user-chosen resolvers should be transparently disclosed in your Privacy Policy and Play Console Data Safety notes if Play automated checks inspect outbound DNS/network traffic.
- **VpnService Declaration:**
  - Category: Parental controls / Device security / Content filtering.
  - Prominent disclosure implemented in-app before `VpnService.prepare()` (`HomeDashboardScreen._handleProtectionToggle`).
- **Foreground Service Declaration (`specialUse`):**
  - Manifest declares `FOREGROUND_SERVICE_SPECIAL_USE` + `PROPERTY_SPECIAL_USE_FGS_SUBTYPE`.
  - Play Console requires a short screencast showing VPN toggle + persistent ongoing notification with `Pause` button.
- **Important Pre-Submission Manifest Action:**
  - Remove `<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />` from `AndroidManifest.xml` before building your **Google Play** `.aab` (keep it only in direct/sideload builds per `docs/APP_UPDATES_GUIDE.md`).

---

## 5. Compliance Audit Matrix

| Requirement | Official Source | Implementation Status | Notes / Outstanding Action |
|---|---|---|---|
| Prominent VPN Disclosure + Affirmative Consent | Google Play `VpnService` Policy | **Implemented** | Dedicated dialog before `VpnService.prepare()` + stored version/timestamp (`consent_records`) |
| Separate Terms / Privacy Acceptance | DPDP Rules 2025 / GDPR | **Implemented** | Unchecked checkbox on Onboarding Screen 3; zero preselected optional consents |
| Detailed Logging Opt-In & Withdrawal | DPDP Act / GDPR Art. 7 | **Implemented** | Off by default; explicit consent timestamp recorded & withdrawable in Consent screen |
| Material Policy Change Notice | DPDP / GDPR / Consumer Law | **Implemented** | Version mismatch triggers Dashboard notice (`needsPolicyUpdateAck`) |
| 34-Section Privacy Policy & 44-Section Terms | Project Spec & Multi-Jurisdiction | **Implemented** | Single source in `lib/core/constants/legal_*.dart` + Markdown + static HTML |
| Grievance Officer & Escalation Notice | DPDP Act 2023 / IT Rules | **Implemented (Placeholders)** | Replace `[GRIEVANCE_OFFICER_NAME]` & `[GRIEVANCE_EMAIL]` before release |
| Official Website Integration | Project Spec §15 | **Standalone HTML Generated** | **Gap:** No existing website directory existed in `d:\blocker`; generated static HTML pages in `docs/website_legal/` ready to deploy |
| Play Store `REQUEST_INSTALL_PACKAGES` Separation | Google Play Policy | **Documented** | Remove permission from manifest prior to Play Store AAB upload |

---

## 6. Missing Business Information (Developer Must Supply Before Public Release)

Replace all `[...]` placeholders in `lib/core/constants/legal_config.dart` (and regenerate `docs/PRIVACY_POLICY.md`, `docs/TERMS_AND_CONDITIONS.md`, and `docs/website_legal/`):
1. `[DEVELOPER_NAME]`
2. `[LEGAL_ENTITY_NAME]` (sole proprietor / LLP / Pvt. Ltd. / Inc.)
3. `[OFFICIAL_WEBSITE_URL]`
4. `[REGISTERED_ADDRESS]`
5. `[GOVERNING_LAW_AND_JURISDICTION]`
6. `[SUPPORT_EMAIL]`
7. `[PRIVACY_EMAIL]`
8. `[SECURITY_EMAIL]`
9. `[GRIEVANCE_OFFICER_NAME]` and `[GRIEVANCE_EMAIL]`
10. Official deployed URLs for `/privacy-policy` and `/terms-and-conditions` for Google Play Console listing.

---

## 7. Matters Requiring Professional Legal Counsel Review
1. **Google Play Data Safety Mapping of Third-Party DNS Resolution:** Confirm whether your selected default DNS provider (`1.1.1.3`) requires any specific Data Safety checkbox under current Play Console rules.
2. **CERT-In 2022 VPN Directive Applicability:** Confirm written legal opinion that an on-device DNS-only local `VpnService` with no remote tunnel servers and no user accounts falls outside CERT-In's subscriber-VPN logging scope.
3. **GPL-3.0 Blocklist Licensing (`HaGeZi`):** If distributing SafeShield commercially as closed-source software, verify with counsel whether fetching GPL-3.0 HaGeZi lists dynamically on-device vs. switching purely to MIT/CC0 blocklists (e.g., StevenBlack MIT, abuse.ch CC0) is required for your distribution model.
4. **Age Threshold & Parental Consent Mechanics:** Verify DPDP Act / Rules 2025 verifiable parental consent requirements ahead of the May 13, 2027 Phase 3 enforcement deadline if targeting household minors in India.
