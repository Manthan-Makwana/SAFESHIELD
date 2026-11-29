import 'package:safeshield/core/constants/legal_config.dart';
import 'package:safeshield/core/constants/legal_privacy_sections.dart';

class LegalDocumentSpec {
  const LegalDocumentSpec({
    required this.keyId,
    required this.title,
    required this.subtitle,
    required this.version,
    required this.webPath,
    required this.sections,
  });

  final String keyId;
  final String title;
  final String subtitle;
  final String version;
  final String webPath;
  final List<LegalSection> sections;
}

abstract final class LegalSpecializedDocs {
  static final LegalDocumentSpec vpnDisclosure = LegalDocumentSpec(
    keyId: 'vpn',
    title: 'VPN Usage & Network Filtering Disclosure',
    subtitle: 'How SafeShield uses Android VpnService locally without remote VPN servers',
    version: LegalConfig.vpnDisclosureVersion,
    webPath: LegalConfig.pathVpnDisclosure,
    sections: const [
      LegalSection(
        id: 'why_vpn',
        title: '1. Why SafeShield Requires Android VPN Permission',
        paragraphs: [
          'Android does not permit standard non-root applications to filter website lookups system-wide across browsers and apps except through the official android.net.VpnService API.',
          'SafeShield requests Android VPN permission solely to operate an on-device DNS filtering interface—not to sell or operate a remote commercial VPN tunnel.',
        ],
      ),
      LegalSection(
        id: 'local_vs_remote',
        title: '2. Local Processing vs. External Routing',
        paragraphs: [
          'SafeShield configures a local TUN interface (10.111.222.1/32 and fd11:1111:1111::1/128) and routes ONLY the virtual DNS endpoints 10.111.222.2/32 and fd11:1111:1111::2/128 into that interface.',
          '• SafeShield does NOT route your general internet traffic through remote VPN servers.',
          '• SafeShield is NOT an anonymous VPN or IP-hiding service—your public IP address remains your ISP or mobile carrier IP address.',
          '• Regular web, video, email, and messaging connections flow directly over your Wi-Fi or 4G/5G network.',
        ],
      ),
      LegalSection(
        id: 'accessed_stored_transmitted',
        title: '3. Network Information Accessed, Stored & Transmitted',
        paragraphs: [
          '• Accessed in Memory: Only outgoing UDP/TCP port-53 DNS queries (domain name and record type), cached temporarily up to 3,600 seconds (max 2,048 entries) in RAM, plus ConnectivityManager network state (Wi-Fi/Mobile/Offline and Private DNS status).',
          '• Stored Locally: Aggregate daily blocked DNS counts per category and VPN session durations. Detailed blocked domain logs are OFF by default and stored locally only if you explicitly enable them.',
          '• Transmitted Externally: Blocked queries never leave your phone. Allowed domain lookups are forwarded over protected sockets (UDP/TCP 53 or optional RFC 8484 DoH) to the Upstream DNS Provider you select.',
        ],
      ),
      LegalSection(
        id: 'https_encryption',
        title: '4. HTTPS Inspection & Traffic Encryption',
        paragraphs: [
          'SafeShield NEVER installs root TLS/SSL certificates and NEVER decrypts or inspects private HTTPS page contents, passwords, banking sessions, emails, or encrypted chat messages.',
          'Standard upstream DNS queries use UDP/TCP port 53 unless you enable "Encrypt Upstream DNS (DoH)" in Settings → DNS & Blocklists.',
        ],
      ),
      LegalSection(
        id: 'controls_and_limits',
        title: '5. User Controls, Compatibility & Known Limitations',
        paragraphs: [
          '• Enable or Disable Anytime: Toggle protection on the Home Dashboard, tap "Pause" in the persistent foreground notification, or revoke VPN permission in Android Settings.',
          '• Single-VPN Limit: Android allows only one active VpnService at a time. Starting another VPN app automatically disconnects SafeShield.',
          '• Connectivity Effects: If your device goes offline or upstream DNS servers are unreachable, SafeShield returns SERVFAIL and transitions to Reconnecting/Error instead of silently pretending to protect you.',
          '• Known Bypass Paths: Android Private DNS (DoT), browser-internal DoH, external proxies, and direct raw IP connections can bypass port-53 DNS filtering.',
        ],
      ),
    ],
  );

  static final LegalDocumentSpec acceptableUse = LegalDocumentSpec(
    keyId: 'aup',
    title: 'Acceptable Use Policy',
    subtitle: 'Permitted personal, family, and authorized device use standards',
    version: LegalConfig.acceptableUseVersion,
    webPath: LegalConfig.pathAcceptableUse,
    sections: const [
      LegalSection(
        id: 'authorized_use',
        title: '1. Authorized Personal, Parental & Device Management Use',
        paragraphs: [
          'SafeShield may be used only on Android devices that you own, or devices for which you are the legal parent, guardian, or authorized administrator acting with transparent disclosure and lawful consent.',
        ],
      ),
      LegalSection(
        id: 'prohibited_conduct',
        title: '2. Prohibited Surveillance, Malicious & Abusive Conduct',
        paragraphs: [
          'You must NOT use SafeShield to:',
          '• Covertly monitor, track, or restrict an adult\'s personal device without their knowledge and consent.',
          '• Conduct unlawful stalking, workplace spying, or unauthorized network interference.',
          '• Attempt denial-of-service or automated scraping against public upstream DNS providers or GitHub blocklist mirrors.',
          '• Repackage, strip cryptographic verification from, or distribute modified SafeShield binaries.',
        ],
      ),
      LegalSection(
        id: 'enforcement_reporting',
        title: '3. Reporting Violations & Consequences',
        paragraphs: [
          'Suspected misuse or distribution of tampered SafeShield APKs may be reported to ${LegalConfig.supportEmail} or ${LegalConfig.securityEmail}. Violation of this policy automatically terminates your license to use SafeShield.',
        ],
      ),
    ],
  );

  static final LegalDocumentSpec disclaimer = LegalDocumentSpec(
    keyId: 'disclaimer',
    title: 'Content Filtering & Protection Disclaimer',
    subtitle: 'Transparent scope and technical boundaries of DNS-level filtering',
    version: LegalConfig.disclaimerVersion,
    webPath: LegalConfig.pathDisclaimer,
    sections: const [
      LegalSection(
        id: 'no_guarantee',
        title: '1. No Guarantee of Complete Blocking Accuracy',
        paragraphs: [
          'SafeShield relies on DNS domain matching, public third-party blocklists, and optional family-safe DNS resolvers. Newly registered domains, rotating subdomains, or unlisted websites may not be blocked immediately, and legitimate domains may occasionally be misclassified (over-blocked).',
        ],
      ),
      LegalSection(
        id: 'technical_bypasses',
        title: '2. Technical & Operating System Limitations',
        paragraphs: [
          '• Encrypted DNS: Android System Private DNS (DoT) or browser/app-level DNS-over-HTTPS (DoH) and third-party proxies can bypass local VPN port-53 filtering.',
          '• In-App Media: DNS blocking operates at the domain level only and cannot filter individual images, videos, or messages inside encrypted multi-purpose social or messaging apps.',
          '• Direct IP Access: Connections directly to numeric IP addresses bypass DNS resolution.',
          '• OS Interruptions: Device restarts (without Always-on VPN enabled), aggressive OEM battery savers, or activating another VPN app will interrupt SafeShield protection.',
          '• Network Outages: Resolving uncached allowed websites and fetching blocklist updates require active internet connectivity.',
        ],
      ),
      LegalSection(
        id: 'non_medical_parental',
        title: '3. Not a Substitute for Supervision, Medical, or Behavioral Care',
        paragraphs: [
          '• Parental Supervision: SafeShield is a supportive technical tool and is NOT a replacement for active, responsible parental guidance and online safety education.',
          '• Non-Medical Tool: SafeShield does not provide medical, psychological, clinical, or addiction-recovery diagnosis or treatment, and cannot guarantee behavioral outcomes.',
        ],
      ),
    ],
  );

  static final LegalDocumentSpec dataRetention = LegalDocumentSpec(
    keyId: 'retention',
    title: 'Data Retention & Deletion Policy',
    subtitle: 'Exact local storage timelines, automatic pruning, and erasure controls',
    version: LegalConfig.dataRetentionVersion,
    webPath: LegalConfig.pathDataRetention,
    sections: const [
      LegalSection(
        id: 'categories_periods',
        title: '1. Retained Categories & Actual Retention Periods',
        paragraphs: [
          'SafeShield stores zero user browsing data on developer servers. On your device:',
          '• In-Memory DNS Cache (DnsCache): Ephemeral RAM only, 30–3,600 seconds TTL (max 2,048 entries), cleared immediately on rule change or VPN stop.',
          '• Aggregate Daily Category Counts & VPN Session Durations (safeshield_native.db): Retained for your configured retention period—7, 30 (default), or 90 days—and pruned automatically when retention settings update.',
          '• Detailed Blocked Domain Events (blocked_events): Disabled by default. When enabled, capped at 2,500 most recent entries and pruned per your 7/30/90-day retention setting.',
          '• Settings, Custom Rules, Focus Schedules, False-Positive Reports & Consent Records (safeshield_app.db): Retained locally until edited, reset, or uninstalled.',
          '• Downloaded APK Cache (cacheDir/updates/): Cleared before each new update download.',
        ],
      ),
      LegalSection(
        id: 'deletion_export_backups',
        title: '2. Deletion Procedures, Backups & Export',
        paragraphs: [
          '• User-Initiated Deletion: Tap Settings → Privacy → Clear Activity History to delete all daily counters, VPN session records, and detailed event logs immediately.',
          '• Backups Disabled: AndroidManifest.xml sets android:allowBackup="false" and android:fullBackupContent="false", preventing automatic Android cloud/ADB backup retention of your local databases.',
          '• Uninstall Behavior: Uninstalling SafeShield causes Android to remove the entire private app storage directory.',
          '• Export Options: Export your configuration & summary JSON (Settings → Privacy → Export Personal Data) or export custom blocklist/allowlist rules via Android\'s Storage Access Framework.',
          '• Legal Exceptions: Because SafeShield stores no server-side user logs, developers hold no user logs subject to legal retention.',
        ],
      ),
    ],
  );

  static final LegalDocumentSpec childrensPrivacy = LegalDocumentSpec(
    keyId: 'children',
    title: 'Children\'s Privacy & Parental Consent Policy',
    subtitle: 'Audience scope, parental/guardian responsibilities, and zero child tracking',
    version: LegalConfig.childrensPrivacyVersion,
    webPath: LegalConfig.pathChildrensPrivacy,
    sections: const [
      LegalSection(
        id: 'audience',
        title: '1. Intended Audience & Child-Directed Scope',
        paragraphs: [
          'SafeShield is a general-audience network filtering and family digital-safety utility. It is not directed at children as a social, gaming, or interactive service, and contains no user accounts, chat rooms, or behavioral advertising.',
        ],
      ),
      LegalSection(
        id: 'child_data_and_consent',
        title: '2. Children\'s Personal Information & Verifiable Parental Consent',
        paragraphs: [
          'SafeShield collects zero personal data of minors (or adults) on developer servers. Under India\'s DPDP Act, 2023 (child = under 18) and US COPPA (child = under 13):',
          '• A parent or legal guardian must install, review legal disclosures for, grant Android VPN permission on, and configure SafeShield when deploying it on a child\'s device.',
          '• SafeShield performs ZERO behavioral monitoring, ad profiling, or cross-app tracking of children.',
        ],
      ),
      LegalSection(
        id: 'parental_rights',
        title: '3. Parental Access, Deletion & Withdrawal Controls',
        paragraphs: [
          'Parents and guardians can inspect all local rules and settings directly on the device, disable optional Detailed Domain Logging, wipe all local statistics via Settings → Privacy → Clear Activity History, withdraw VPN consent at any time, or contact ${LegalConfig.grievanceEmail} with any child privacy inquiry.',
        ],
      ),
    ],
  );

  static final LegalDocumentSpec thirdPartyServices = LegalDocumentSpec(
    keyId: 'third_party',
    title: 'Third-Party Services & DNS Providers Disclosure',
    subtitle: 'Verified upstream DNS resolvers and public blocklist sources',
    version: LegalConfig.thirdPartyVersion,
    webPath: LegalConfig.pathThirdParty,
    sections: const [
      LegalSection(
        id: 'dns_providers',
        title: '1. Integrated Upstream DNS Resolvers (User-Selectable)',
        paragraphs: [
          'Only permitted DNS domain queries (never full URLs or HTTPS traffic) are forwarded to the single upstream resolver selected by you:',
          '• Cloudflare Family DNS (Default — 1.1.1.3 / 1.0.0.3, DoH https://family.cloudflare-dns.com/dns-query) & Cloudflare Standard (1.1.1.1 / 1.0.0.1)\n'
              '  Purpose: DNS resolution & optional upstream malware/adult filtering.\n'
              '  Data Shared: Queried domain name + client IP address.\n'
              '  Retention: Non-volatile source IP not stored; diagnostic packet sampling <=0.05% purged rapidly per Cloudflare docs.\n'
              '  Privacy: https://www.cloudflare.com/privacypolicy/ | Terms: https://www.cloudflare.com/terms/',
          '• CleanBrowsing Family Filter (185.228.168.168 / 185.228.169.168, DoH https://doh.cleanbrowsing.org/doh/family-filter/)\n'
              '  Purpose: Family-safe DNS filtering.\n'
              '  Data Shared: Queried domain name + client IP address.\n'
              '  Retention: Free public resolver states no PII/query logs retained; anonymized aggregates kept for operations.\n'
              '  Privacy: https://cleanbrowsing.org/privacy | Terms: https://cleanbrowsing.org/terms',
          '• AdGuard Family DNS (94.140.14.15 / 94.140.15.16, DoH https://family.adguard-dns.com/dns-query)\n'
              '  Purpose: Adult, ad, tracker & phishing DNS filtering.\n'
              '  Data Shared: Queried domain name + client IP address.\n'
              '  Privacy: https://adguard-dns.io/en/privacy.html | Terms: https://adguard-dns.io/en/eula.html',
          '• Quad9 Security DNS (9.9.9.9 / 149.112.112.112, DoH https://dns.quad9.net/dns-query)\n'
              '  Purpose: Threat-intelligence malware/phishing DNS blocking (operated by non-profit Quad9 Foundation, Switzerland).\n'
              '  Retention: Client IP addresses kept in RAM only for response delivery, never persisted to disk.\n'
              '  Privacy: https://quad9.net/privacy/policy/ | Compliance: https://quad9.net/privacy/compliance/',
          '• Custom DNS Server (User-Entered IPv4/IPv6): Governed by the operator of the IP address you configure.',
        ],
      ),
      LegalSection(
        id: 'blocklist_sources',
        title: '2. Public Domain Blocklist Sources (HTTPS Only)',
        paragraphs: [
          '• StevenBlack Unified Hosts & Extensions (raw.githubusercontent.com/StevenBlack/hosts) — MIT License. Static hosts files fetched over HTTPS; no user data transmitted.',
          '• HaGeZi DNS Blocklists (raw.githubusercontent.com/hagezi/dns-blocklists) — GNU GPL-3.0 License. Static domain lists fetched over HTTPS; no user data transmitted.',
        ],
      ),
      LegalSection(
        id: 'optional_updater',
        title: '3. Optional User-Configured App Update Server',
        paragraphs: [
          'SafeShield includes an inbuilt APK updater that is dormant until an HTTPS version.json manifest URL is configured. When configured, it performs HTTPS GET requests for version.json and matching APKs (verifying SHA-256 and signing certificates). SafeShield bundles ZERO analytics, crash-reporting, or advertising SDKs.',
        ],
      ),
    ],
  );

  static final LegalDocumentSpec securityPolicy = LegalDocumentSpec(
    keyId: 'security',
    title: 'Security & Vulnerability Disclosure Policy',
    subtitle: 'Implemented safeguards and responsible security reporting',
    version: LegalConfig.securityPolicyVersion,
    webPath: LegalConfig.pathSecurity,
    sections: const [
      LegalSection(
        id: 'implemented_controls',
        title: '1. Verified Technical Safeguards',
        paragraphs: [
          '• Strict Mode PINs: PBKDF2WithHmacSHA256 (120,000 iterations), 16-byte SecureRandom salt, constant-time verification, sealed with AndroidKeyStore AES-256-GCM.',
          '• Transport Security: Cleartext HTTP disabled via network_security_config.xml; HTTPS-only blocklist and app-update fetches.',
          '• Update Integrity: Gzipped blocklists validated with CRC32 + atomic rollback; APK updates validated with SHA-256 + matching signing certificate.',
          '• No Unverified Claims: SafeShield does not claim third-party security certifications or independent formal audits unless expressly obtained and published.',
        ],
      ),
      LegalSection(
        id: 'reporting',
        title: '2. Responsible Vulnerability Reporting & Prohibited Testing',
        paragraphs: [
          '• Contact: Report security vulnerabilities privately to ${LegalConfig.securityEmail} with clear reproduction steps and affected version.',
          '• Scope: SafeShield Android app (${LegalConfig.applicationId}), DNS/IP packet parsers, MethodChannel bridge, and legal web pages.',
          '• Prohibited Activities: Do not test against third-party DNS providers or GitHub servers, do not perform denial-of-service attacks, and do not access data belonging to other users.',
          '• Note: SafeShield does not currently offer a paid bug bounty program or guaranteed SLA response timeline, though all good-faith reports are reviewed seriously.',
        ],
      ),
    ],
  );

  static final List<LegalDocumentSpec> allSpecialized = [
    vpnDisclosure,
    acceptableUse,
    disclaimer,
    dataRetention,
    childrensPrivacy,
    thirdPartyServices,
    securityPolicy,
  ];

  static LegalDocumentSpec? byKey(String key) {
    for (final doc in allSpecialized) {
      if (doc.keyId == key) return doc;
    }
    return null;
  }
}
