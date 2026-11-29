import 'package:safeshield/core/constants/legal_config.dart';

class LegalSection {
  const LegalSection({
    required this.id,
    required this.title,
    required this.paragraphs,
  });

  final String id;
  final String title;
  final List<String> paragraphs;
}

abstract final class LegalPrivacySections {
  static const String effectiveDate = LegalConfig.effectiveDate;
  static const String lastUpdatedDate = LegalConfig.lastUpdatedDate;
  static const String version = LegalConfig.privacyPolicyVersion;

  static const List<LegalSection> sections = [
    LegalSection(
      id: 'introduction',
      title: '1. Introduction',
      paragraphs: [
        'This Privacy Policy explains how ${LegalConfig.appName} ("SafeShield", "the Application", "we", "us", or "our") processes, stores, protects, and discloses information when you install or use the SafeShield Android application and visit SafeShield\'s official legal and informational web pages.',
        'SafeShield is a local-first, offline-capable DNS content filtering and digital protection application for Android. We distinguish clearly between information processed ephemerally in device memory, information stored locally on your device, and domain lookup queries transmitted externally only when necessary for DNS resolution or user-initiated/scheduled updates.',
      ],
    ),
    LegalSection(
      id: 'scope',
      title: '2. Scope of the Privacy Policy',
      paragraphs: [
        'This Privacy Policy applies to the SafeShield Android mobile application (${LegalConfig.applicationId}) and the legal/documentation web pages hosted at ${LegalConfig.officialWebsite}.',
        'It does not govern third-party websites, applications, or external DNS resolvers that you connect to independently or select as your upstream DNS provider.',
      ],
    ),
    LegalSection(
      id: 'identity',
      title: '3. Developer or Company Identity',
      paragraphs: [
        '• Application Name: ${LegalConfig.appName} (${LegalConfig.applicationId})',
        '• Developer Name: ${LegalConfig.developerName}',
        '• Legal Entity / Data Fiduciary: ${LegalConfig.legalEntityName}',
        '• Registered Address: ${LegalConfig.registeredAddress}',
        '• Official Website: ${LegalConfig.officialWebsite}',
        '• Privacy Contact: ${LegalConfig.privacyEmail}',
      ],
    ),
    LegalSection(
      id: 'definitions',
      title: '4. Definitions',
      paragraphs: [
        '• "DNS Query": A Domain Name System lookup (for example, resolving "example.com" to an IP address) containing the queried domain name and record type—not full URL paths, query strings, form fields, cookies, or message bodies.',
        '• "Local TUN Interface": A virtual network interface created in device memory via Android\'s android.net.VpnService API.',
        '• "Upstream DNS Resolver": The external DNS server selected by you in Settings (default: Cloudflare Family DNS 1.1.1.3) to resolve domain names not blocked locally.',
        '• "Detailed Domain Logging": An optional, off-by-default toggle that records blocked hostnames and timestamps locally on your device.',
        '• "Data Principal / Data Subject": The individual user whose data is processed under applicable laws such as India\'s DPDP Act, 2023 or the EU/UK GDPR.',
      ],
    ),
    LegalSection(
      id: 'info_we_collect',
      title: '5. Information We Collect (Developer-Side vs. On-Device)',
      paragraphs: [
        'Developer-Side Collection: SafeShield does not operate backend user accounts, analytics servers, advertising networks, or remote logging databases. SafeShield developers do not collect or receive your browsing history, DNS queries, IP addresses, or custom rules.',
        'On-Device Processing & Storage: SafeShield processes DNS domain names ephemerally in device memory to apply filtering rules, stores aggregate daily blocked counts per category locally in SQLite, stores your preferences/rules locally, and stores blocked domain hostnames locally ONLY if you explicitly opt in to Detailed Domain Logging.',
      ],
    ),
    LegalSection(
      id: 'info_not_collected',
      title: '6. Information We Do Not Collect',
      paragraphs: [
        'SafeShield never collects, accesses, decrypts, or transmits:',
        '• Full website URLs, webpage HTML, search queries, form inputs, cookies, or session tokens.',
        '• Email contents, email headers, SMS messages, or chat messages inside messaging applications.',
        '• HTTPS encrypted payloads (SafeShield never installs a root TLS/SSL certificate).',
        '• Contacts, call logs, photos, camera, microphone, or GPS location.',
        '• Advertising IDs (AAID), IMEI, SIM serial numbers, or hardware MAC addresses.',
        '• User account credentials, payment card numbers, or subscription billing records (SafeShield has no user accounts or in-app payments).',
      ],
    ),
    LegalSection(
      id: 'info_auto_processed',
      title: '7. Information Processed Automatically',
      paragraphs: [
        'When SafeShield protection is active, the following technical signals are processed automatically in local memory:',
        '• Outgoing DNS query packets (queried domain name, DNS record type such as A/AAAA, transaction ID) routed to the local TUN DNS endpoints.',
        '• Network connectivity metadata from Android ConnectivityManager (connection type label such as Wi-Fi, Mobile 5G, Mobile 4G, Ethernet, or Offline, and whether Android Private DNS is active).',
        '• Ephemeral in-memory DNS cache entries (DnsCache, bounded to 2,048 entries with 30–3,600 second TTL, cleared on rule changes or service stop).',
      ],
    ),
    LegalSection(
      id: 'vpn_network_processing',
      title: '8. VPN and Network Data Processing',
      paragraphs: [
        'SafeShield creates a local DNS-only TUN interface with virtual addresses 10.111.222.1/32 (IPv4) and fd11:1111:1111::1/128 (IPv6), routing ONLY the virtual DNS endpoints 10.111.222.2/32 and fd11:1111:1111::2/128 through the TUN interface.',
        'All regular web, video, email, messaging, and app traffic travels directly over your device\'s physical Wi-Fi or mobile interface without entering SafeShield\'s TUN interface. SafeShield excludes its own package name (addDisallowedApplication) to prevent routing loops.',
        'When Android displays its standard system notice stating that network activity may be visible to "the VPN provider," that refers solely to the SafeShield app running locally on your device.',
      ],
    ),
    LegalSection(
      id: 'dns_queries',
      title: '9. DNS Queries and Domain Filtering',
      paragraphs: [
        'Each DNS query entering the local TUN interface is evaluated in memory against SafeShield\'s deterministic precedence order: (1) Custom Allowlist, (2) Custom Blocklist, (3) Firefox DoH Canary (use-application-dns.net), (4) Active Focus Mode, and (5) Enabled Category Blocklists.',
        'If blocked, SafeShield generates a local NXDOMAIN (or optional 0.0.0.0/::) response immediately—the query is never sent to any external server. If allowed, only the DNS domain query is forwarded to your selected Upstream DNS Resolver via protected sockets (UDP/TCP port 53 or optional RFC 8484 DNS-over-HTTPS).',
      ],
    ),
    LegalSection(
      id: 'browsing_logs',
      title: '10. Browsing History and Activity Logs',
      paragraphs: [
        'SafeShield does not record full browsing history. By default, SafeShield records only anonymous-style local aggregate counters (date key YYYY-MM-DD, category ID, total blocked DNS requests count) and VPN session start/end durations in safeshield_native.db.',
        'Optional Detailed Domain Logging: Disabled by default. Only if you explicitly enable "Detailed Domain Logging" does SafeShield store blocked domain names and timestamps locally in the blocked_events table (capped at 2,500 most recent events and pruned by your retention setting). Note that DNS request counts represent individual DNS queries, not deduplicated website visits.',
      ],
    ),
    LegalSection(
      id: 'device_info',
      title: '11. Device Information',
      paragraphs: [
        'SafeShield reads local runtime metadata (app versionName, versionCode, Android SDK level, Android release version, device manufacturer/model, and supported CPU ABI such as arm64-v8a) locally via PackageManager and android.os.Build to display version diagnostics in Settings and select the matching APK ABI if you use the optional Software Updates feature.',
        'Device model and version strings are not sent to any telemetry server. During HTTPS blocklist downloads or update checks, only standard HTTP request headers (such as User-Agent "SafeShield-Android/...") are sent to the target server.',
      ],
    ),
    LegalSection(
      id: 'app_permissions',
      title: '12. Application Permissions',
      paragraphs: [
        '• BIND_VPN_SERVICE: Required to create the local on-device DNS TUN interface after user consent.',
        '• INTERNET: Required to forward allowed DNS queries to your chosen upstream DNS resolver, download HTTPS blocklist updates, and optionally check user-configured app update manifests.',
        '• ACCESS_NETWORK_STATE: Used locally to detect Wi-Fi/Mobile/Offline transitions and Android Private DNS status.',
        '• FOREGROUND_SERVICE & FOREGROUND_SERVICE_SPECIAL_USE: Required on Android 9+ and Android 14+ (API 34+) to maintain reliable background VPN protection with a persistent notification.',
        '• POST_NOTIFICATIONS (Android 13+ runtime permission): Displays protection status notifications, optional blocked-website alerts (off by default), and optional app update notifications.',
        '• USE_BIOMETRIC: Optional biometric authentication (BiometricPrompt) for Strict Mode settings lock.',
        '• PACKAGE_USAGE_STATS (Optional Usage Access permission): Used strictly on-device only when you configure App Blocker launch locks so SafeShield can detect the currently active foreground app package and lock blocked apps immediately. Foreground package checks run ephemerally in RAM and are never retained as an app-usage log or transmitted externally.',
        '• SYSTEM_ALERT_WINDOW (Optional Display Over Other Apps permission): Enables SafeShield to display its lock screen cleanly when a blocked application opens.',
        '• Launcher App Queries (PackageManager MAIN/LAUNCHER): Used strictly locally to populate the App Blocker picker with your installed apps; your app list never leaves your device.',
        '• RECEIVE_BOOT_COMPLETED: Allows WorkManager and App Blocker boot receivers to reschedule background updates and restore active protection after device restart.',
        '• REQUEST_INSTALL_PACKAGES (Direct APK distribution builds only): Allows launching Android\'s package installer after SHA-256 and signing-certificate verification when you choose to install an app update from the official GitHub HTTPS manifest. (Removed in Google Play Store builds.)',
      ],
    ),
    LegalSection(
      id: 'local_storage',
      title: '13. Local Data Storage',
      paragraphs: [
        'All persistent data is stored inside Android\'s private app sandbox with android:allowBackup="false" and android:fullBackupContent="false":',
        '• safeshield_app.db: User settings, theme/language preferences, category selections, custom domain rules, App Blocker rules (app_block_rules), Focus sessions/schedules, consent version/timestamp records, and local false-positive reports.',
        '• safeshield_native.db: Daily category block counts, optional detailed blocked events, VPN session durations, blocklist metadata, and custom rule mirror.',
        '• SharedPreferences: Runtime filtering snapshot flags (safeshield_native_config), App Blocker launch rules (safeshield_app_blocker_prefs), PBKDF2-salted & Keystore-sealed Strict Mode PIN data (safeshield_security_prefs), and updater preferences (safeshield_updater_prefs).',
        '• Blocklist Snapshots & Update Cache: Gzipped CRC32-verified snapshots (active_blocklist.bin.gz, backup_blocklist.bin.gz) in internal filesDir, and temporary verified APK downloads in cacheDir/updates/.',
      ],
    ),
    LegalSection(
      id: 'cloud_storage',
      title: '14. Cloud Data Storage',
      paragraphs: [
        'Not applicable in the current version. SafeShield operates offline-first and stores zero user data in any SafeShield cloud database or user account.',
      ],
    ),
    LegalSection(
      id: 'purpose_processing',
      title: '15. Purpose of Data Processing',
      paragraphs: [
        'Information processed locally on your device is used strictly to:',
        '• Perform on-device DNS domain filtering across enabled categories, custom rules, and Focus schedules.',
        '• Forward permitted domain lookups to your chosen Upstream DNS Resolver and enforce DNS-level SafeSearch / YouTube Restricted Mode when enabled.',
        '• Display accurate Activity statistics and VPN session status.',
        '• Enforce Strict Mode PIN/biometric settings locks.',
        '• Download and verify public domain blocklists and user-configured application updates.',
      ],
    ),
    LegalSection(
      id: 'legal_basis',
      title: '16. Applicable Legal Basis for Processing',
      paragraphs: [
        'Depending on your jurisdiction:',
        '• India DPDP Act, 2023 & DPDP Rules, 2025: Explicit, free, specific, informed, unconditional, and unambiguous consent (for VPN activation, policy acknowledgement, and opt-in Detailed Domain Logging), plus legitimate/certain legitimate uses where strictly necessary to deliver requested device-level filtering.',
        '• EU/UK GDPR: Consent (Article 6(1)(a)) for optional features such as Detailed Domain Logging and VPN activation, and Performance of a Requested Service / Legitimate Interests (Article 6(1)(b)/(f)) strictly for local filtering operation.',
      ],
    ),
    LegalSection(
      id: 'third_party_providers',
      title: '17. Third-Party Service Providers',
      paragraphs: [
        'SafeShield does not bundle third-party advertising, analytics, or crash-reporting SDKs. External communication occurs only with:',
        '• Your selected Upstream DNS Resolver (Cloudflare Family 1.1.1.3 / Standard 1.1.1.1, CleanBrowsing Family, AdGuard Family, Quad9, or your Custom DNS), which receives allowed DNS domain queries and your device IP address as required for DNS resolution.',
        '• Public Blocklist Hosts (raw.githubusercontent.com hosting StevenBlack MIT Hosts and HaGeZi GPL-3.0 lists), which receive HTTPS GET requests to fetch static domain list files.',
        '• Optional User-Configured App Update Server (disabled until you configure an HTTPS manifest URL), which receives HTTPS GET requests for version.json and matching APKs.',
        'Full provider URLs, terms, and retention summaries are published in SafeShield\'s Third-Party Services Disclosure.',
      ],
    ),
    LegalSection(
      id: 'info_sharing',
      title: '18. Information Sharing and Disclosure',
      paragraphs: [
        'We do not sell, rent, trade, or share personal information with advertisers, data brokers, or marketing partners. External disclosure occurs solely when your device sends permitted DNS queries to your chosen Upstream DNS Resolver or downloads public blocklist/update files over HTTPS.',
      ],
    ),
    LegalSection(
      id: 'international_transfers',
      title: '19. International Data Transfers',
      paragraphs: [
        'SafeShield developers do not transfer your data internationally because no SafeShield server collects it. However, if you select an anycast or foreign Upstream DNS Resolver (such as Cloudflare, CleanBrowsing, AdGuard, or Quad9), permitted DNS domain queries may be routed to the nearest resolver PoP globally in accordance with that provider\'s privacy policy.',
      ],
    ),
    LegalSection(
      id: 'retention_periods',
      title: '20. Data Retention Periods',
      paragraphs: [
        '• Ephemeral DNS Cache: 30 to 3,600 seconds in RAM; cleared on rule changes or VPN stop.',
        '• Activity Statistics, Sessions & Detailed Logs: Automatically pruned according to your configured retention period (7, 30, or 90 days; default 30 days). Detailed logs are additionally capped at 2,500 most recent records.',
        '• Downloaded Update APKs: Stored temporarily in cacheDir/updates/ and overwritten or cleared before new downloads.',
        '• Preferences, Custom Rules, Focus Schedules & Consent Records: Retained locally until modified by you, reset, or uninstalled.',
      ],
    ),
    LegalSection(
      id: 'deletion_procedures',
      title: '21. Data Deletion Procedures',
      paragraphs: [
        'You can delete local activity data immediately at any time:',
        '• Tap Settings → Privacy → Clear Activity History (or Activity → menu → Clear Activity Data) to erase daily counters, VPN session records, and detailed domain logs.',
        '• Adjust Settings → Privacy → Data Retention Period to prune older entries.',
        '• Disable Detailed Domain Logging at any time in Activity or Settings.',
        '• Uninstall SafeShield from Android Settings to permanently delete the entire local app sandbox and all SQLite databases.',
      ],
    ),
    LegalSection(
      id: 'security_measures',
      title: '22. Data Security Measures',
      paragraphs: [
        '• Strict Mode PINs are salted with a 16-byte SecureRandom salt, hashed with PBKDF2WithHmacSHA256 (120,000 iterations), verified in constant time (MessageDigest.isEqual), and sealed using AndroidKeyStore AES-256-GCM.',
        '• Cleartext HTTP traffic is blocked app-wide via network_security_config.xml (cleartextTrafficPermitted="false").',
        '• Blocklist snapshots use CRC32 checksum validation and atomic staging with rollback.',
        '• Optional APK updates verify HTTPS, 64-character SHA-256 checksums, and matching signing certificates.',
        '• android:allowBackup="false" blocks unencrypted ADB/cloud backups of app databases.',
      ],
    ),
    LegalSection(
      id: 'user_rights',
      title: '23. User Privacy Rights',
      paragraphs: [
        'Under applicable laws (including India\'s DPDP Act, 2023 and EU/UK GDPR), you have rights to access, review, export, correct, and erase your data, as well as withdraw consent and seek grievance redressal.',
        'Inside SafeShield, you can inspect all stored categories/rules, export your configuration & summary JSON via Android SAF (Settings → Privacy → Export Personal Data), edit/delete custom rules, clear activity history, and withdraw optional consent.',
      ],
    ),
    LegalSection(
      id: 'consent_withdrawal',
      title: '24. Consent and Withdrawal of Consent',
      paragraphs: [
        '• Optional Detailed Domain Logging is off by default and requires your explicit opt-in; you may toggle it off at any time without affecting VPN content filtering.',
        '• You may turn off local VPN protection at any time from the Home Dashboard toggle or Android\'s persistent notification ("Pause" button), or revoke VPN permission in Android System Settings.',
        '• SafeShield records policy version acknowledgements and timestamps locally in SQLite and never uses preselected optional consent checkboxes.',
      ],
    ),
    LegalSection(
      id: 'childrens_privacy',
      title: '25. Children\'s Privacy',
      paragraphs: [
        'SafeShield is a general-audience digital safety and parental/family content-filtering utility, not an app directed at children for social interaction or behavioral profiling. SafeShield creates no user accounts and collects no personal data of minors on developer servers. Under India\'s DPDP Act, 2023 (threshold: under 18) and US COPPA (threshold: under 13), parents or legal guardians remain responsible for configuring and supervising the device. See our separate Children\'s Privacy & Parental Consent Policy.',
      ],
    ),
    LegalSection(
      id: 'parental_consent',
      title: '26. Parental Consent',
      paragraphs: [
        'Where SafeShield is installed on a minor\'s device by a parent or legal guardian, the parent or guardian must review these disclosures, grant Android VPN permission, and configure Strict Mode / filtering categories with appropriate household transparency. SafeShield performs no behavioral tracking or targeted profiling of any user.',
      ],
    ),
    LegalSection(
      id: 'cookies',
      title: '27. Cookies and Website Technologies',
      paragraphs: [
        'SafeShield\'s standalone legal web pages are static HTML documents that use zero advertising cookies, zero third-party analytics scripts, and zero cross-site trackers. If you host SafeShield web pages on third-party infrastructure (such as GitHub Pages or Cloudflare), your hosting provider\'s standard HTTP server access logs or strictly necessary CDN security checks may apply.',
      ],
    ),
    LegalSection(
      id: 'external_links',
      title: '28. External Website Links',
      paragraphs: [
        'Our documentation and Open-Source Attribution screens include reference URLs to third-party projects (such as GitHub, Cloudflare, CleanBrowsing, AdGuard, and Quad9). We are not responsible for the privacy practices or content of external websites.',
      ],
    ),
    LegalSection(
      id: 'legal_disclosure',
      title: '29. Legal Disclosure Obligations',
      paragraphs: [
        'Because SafeShield operates locally on your device without user accounts or cloud logs, SafeShield developers do not possess user browsing histories or DNS logs to produce. Any external DNS provider selected by you is independently subject to applicable legal process under its own privacy policy.',
      ],
    ),
    LegalSection(
      id: 'policy_changes',
      title: '30. Changes to the Privacy Policy',
      paragraphs: [
        'We may update this Privacy Policy to reflect application changes or legal updates (including phased milestones under India\'s DPDP Rules, 2025—Phase 1 effective November 13, 2025; Consent Manager provisions November 13, 2026; full substantive Fiduciary obligations May 13, 2027).',
        'When a material update increases the Privacy Policy version number, SafeShield displays an in-app notice prompting you to review the updated policy.',
      ],
    ),
    LegalSection(
      id: 'grievance',
      title: '31. Grievance Redressal',
      paragraphs: [
        'In accordance with India\'s Digital Personal Data Protection Act, 2023, DPDP Rules, 2025, and the Information Technology Act, 2000, you may contact our designated Grievance Officer regarding any privacy concern, consent withdrawal, or data complaint:',
        '• Grievance Officer: ${LegalConfig.grievanceOfficerName}',
        '• Grievance Email: ${LegalConfig.grievanceEmail}',
        '• Escalation (India): If a privacy grievance remains unresolved after contacting our Grievance Officer, Data Principals in India have the right to escalate a complaint to the Data Protection Board of India (DPBI).',
      ],
    ),
    LegalSection(
      id: 'contact',
      title: '32. Contact Information',
      paragraphs: [
        '• General Support: ${LegalConfig.supportEmail}',
        '• Privacy & Data Protection: ${LegalConfig.privacyEmail}',
        '• Security & Vulnerability Reports: ${LegalConfig.securityEmail}',
        '• Website: ${LegalConfig.officialWebsite}',
      ],
    ),
    LegalSection(
      id: 'effective_date',
      title: '33. Effective Date and Last Updated Date',
      paragraphs: [
        '• Effective Date: ${LegalConfig.effectiveDate}',
        '• Last Updated Date: ${LegalConfig.lastUpdatedDate}',
      ],
    ),
    LegalSection(
      id: 'version',
      title: '34. Policy Version',
      paragraphs: [
        'Document Version: ${LegalConfig.privacyPolicyVersion} (Professional Compliance Draft — Pending Developer Entity Details & Legal Counsel Review).',
      ],
    ),
  ];
}
