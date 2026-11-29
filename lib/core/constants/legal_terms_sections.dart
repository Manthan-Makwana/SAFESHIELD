import 'package:safeshield/core/constants/legal_config.dart';
import 'package:safeshield/core/constants/legal_privacy_sections.dart';

abstract final class LegalTermsSections {
  static const String effectiveDate = LegalConfig.effectiveDate;
  static const String lastUpdatedDate = LegalConfig.lastUpdatedDate;
  static const String version = LegalConfig.termsVersion;

  static const List<LegalSection> sections = [
    LegalSection(
      id: 'introduction',
      title: '1. Introduction',
      paragraphs: [
        'These Terms and Conditions ("Terms") govern your download, installation, and use of the ${LegalConfig.appName} mobile application (${LegalConfig.applicationId}) and associated legal/support pages at ${LegalConfig.officialWebsite}, provided by ${LegalConfig.developerName} / ${LegalConfig.legalEntityName} ("we", "us", or "our").',
      ],
    ),
    LegalSection(
      id: 'acceptance',
      title: '2. Acceptance of Terms',
      paragraphs: [
        'By checking the acceptance box during onboarding or by installing and using SafeShield, you confirm that you have read, understood, and agree to be bound by these Terms, and acknowledge our Privacy Policy and VPN Usage Disclosure.',
        'If you do not agree to these Terms, do not activate SafeShield and uninstall the Application from your device.',
      ],
    ),
    LegalSection(
      id: 'definitions',
      title: '3. Definitions',
      paragraphs: [
        '• "Application": The SafeShield Android software package, native Kotlin VPN/DNS engine, and bundled baseline domain lists.',
        '• "Local VPN Filter": SafeShield\'s on-device Android VpnService DNS filtering component.',
        '• "Custom Rules": Domain allowlist, blocklist, and Focus Mode configurations created by you on your device.',
        '• "Upstream DNS Provider": The third-party or custom DNS resolver chosen by you in Settings.',
      ],
    ),
    LegalSection(
      id: 'eligibility',
      title: '4. User Eligibility',
      paragraphs: [
        'You must be legally capable of entering into a binding agreement under applicable laws in your jurisdiction, or be using a device configured and supervised by your parent or legal guardian.',
      ],
    ),
    LegalSection(
      id: 'age_requirements',
      title: '5. Age Requirements',
      paragraphs: [
        'SafeShield is intended for adults, families, and parents/legal guardians managing household devices. Individuals under the age of majority (under 18 in India under the DPDP Act, 2023; under 13 in the United States under COPPA; or applicable local age threshold) may use a SafeShield-protected device only under parent/guardian supervision and authorization.',
      ],
    ),
    LegalSection(
      id: 'description_services',
      title: '6. Description of Services',
      paragraphs: [
        'SafeShield provides offline-first, on-device DNS content filtering across 15 categories, custom allowlist/blocklist rules, DNS-level SafeSearch and YouTube Restricted Mode enforcement, Focus Mode timers and weekly schedules, Strict Mode PIN/biometric settings protection, local Activity statistics, HTTPS blocklist updates, and optional self-hosted APK update checks.',
        'SafeShield is NOT a remote VPN proxy, IP-masking service, anonymity network, or antivirus scanner.',
      ],
    ),
    LegalSection(
      id: 'usage_license',
      title: '7. Application Usage License',
      paragraphs: [
        'We grant you a personal, limited, non-exclusive, non-transferable, revocable license to install and run SafeShield on compatible Android devices (Android 7.0 / API 24 and higher) solely for lawful personal, family, or authorized device-management purposes.',
      ],
    ),
    LegalSection(
      id: 'authorized_device',
      title: '8. Authorized Device Usage',
      paragraphs: [
        'You may install and activate SafeShield only on devices that you own, lawfully control, or have explicit consent from the device owner or parent/guardian to configure.',
      ],
    ),
    LegalSection(
      id: 'user_responsibilities',
      title: '9. User Responsibilities',
      paragraphs: [
        'You are responsible for selecting appropriate filtering categories, verifying critical websites via your Custom Allowlist, backing up exported custom rules if needed, and keeping your Android device operating system reasonably updated.',
      ],
    ),
    LegalSection(
      id: 'acceptable_use',
      title: '10. Acceptable Use',
      paragraphs: [
        'Your use of SafeShield must comply with our Acceptable Use Policy and all applicable local, national, and international laws.',
      ],
    ),
    LegalSection(
      id: 'prohibited_activities',
      title: '11. Prohibited Activities',
      paragraphs: [
        'You must not: (a) install SafeShield covertly on another adult\'s device for unauthorized surveillance; (b) reverse-engineer or tamper with SafeShield\'s security verification to distribute Trojanized APKs; (c) abuse public third-party DNS resolvers or blocklist hosts with automated flooding; or (d) misrepresent SafeShield as an anonymity VPN or medical/therapeutic product.',
      ],
    ),
    LegalSection(
      id: 'vpn_functionality',
      title: '12. VPN Service Functionality',
      paragraphs: [
        'SafeShield uses Android\'s VpnService API strictly to capture port-53 DNS lookups locally via a virtual TUN interface. Normal web, email, and messaging payloads bypass the TUN interface and travel directly over your Wi-Fi or mobile data connection.',
      ],
    ),
    LegalSection(
      id: 'content_filtering',
      title: '13. Content Filtering Functionality',
      paragraphs: [
        'SafeShield evaluates normalized domain names locally using the deterministic precedence: Custom Allowlist > Custom Blocklist > Firefox DoH Canary > Focus Mode > Enabled Categories. Legitimate platforms are preserved unless explicitly restricted by you or listed under optional categories you turn on.',
      ],
    ),
    LegalSection(
      id: 'blocking_limitations',
      title: '14. Website Blocking Limitations',
      paragraphs: [
        'DNS filtering cannot intercept Android Private DNS (DNS-over-TLS), browser-internal DNS-over-HTTPS (unless disabled or overridden), external VPNs/proxies, direct raw IP connections, or individual images/videos inside encrypted multi-purpose apps. SafeShield provides a separate Content Filtering Disclaimer detailing all technical limitations.',
      ],
    ),
    LegalSection(
      id: 'user_restrictions',
      title: '15. User-Configured Restrictions',
      paragraphs: [
        'You have full control over Optional categories (Social Media, Online Gaming, Dating, Ads, Trackers, Distractions), Custom Blocklist/Allowlist entries, temporary block durations, Focus schedules, and Strict Mode PIN locks.',
      ],
    ),
    LegalSection(
      id: 'parental_control',
      title: '16. Parental Control Responsibilities',
      paragraphs: [
        'Parents and guardians using SafeShield on family devices are responsible for configuring Android\'s Always-on VPN settings, explaining household rules appropriately, and exercising age-appropriate supervision. SafeShield cannot prevent OS-level uninstalls or factory resets.',
      ],
    ),
    LegalSection(
      id: 'third_party_dns',
      title: '17. Third-Party DNS Services',
      paragraphs: [
        'Allowed DNS queries are forwarded to your selected Upstream DNS Provider (Cloudflare Family, CleanBrowsing Family, AdGuard Family, Cloudflare Standard, Quad9, or Custom DNS). Those services are operated by independent third parties under their own terms and privacy policies.',
      ],
    ),
    LegalSection(
      id: 'third_party_websites',
      title: '18. Third-Party Websites and Services',
      paragraphs: [
        'SafeShield is not responsible for the content, availability, or safety of third-party websites you access or block, nor for external links referenced in open-source attributions.',
      ],
    ),
    LegalSection(
      id: 'internet_connectivity',
      title: '19. Internet Connectivity Requirements',
      paragraphs: [
        'While local rule evaluation and cached DNS entries work offline, resolving uncached allowed domains, downloading remote blocklist updates, and checking optional app updates require an active internet connection.',
      ],
    ),
    LegalSection(
      id: 'permissions',
      title: '20. Application Permissions',
      paragraphs: [
        'SafeShield requires Android VPN permission to filter device DNS traffic and optionally uses Notification, Biometric, Foreground Service, and (in direct APK builds only) Package Install permissions as explained in our Privacy Policy.',
      ],
    ),
    LegalSection(
      id: 'availability',
      title: '21. Service Availability',
      paragraphs: [
        'Because core filtering runs locally on your device, SafeShield remains operational even if external blocklist servers are temporarily unreachable, using your last valid local snapshot. However, availability of external upstream DNS resolvers and third-party blocklist mirrors is outside our control.',
      ],
    ),
    LegalSection(
      id: 'maintenance',
      title: '22. Application Maintenance',
      paragraphs: [
        'We may periodically release bug fixes, blocklist source adjustments, Android API compatibility updates, or security patches. We do not guarantee indefinite maintenance for deprecated Android OS versions.',
      ],
    ),
    LegalSection(
      id: 'software_updates',
      title: '23. Software Updates',
      paragraphs: [
        'Google Play installations receive updates through Google Play. Direct APK installations may check an HTTPS update manifest (when configured) and verify SHA-256 digests and matching signing certificates prior to installation.',
      ],
    ),
    LegalSection(
      id: 'ip_rights',
      title: '24. Intellectual Property Rights',
      paragraphs: [
        'The SafeShield name, logo, geometric shield emblem, custom user interface, and original source code are protected by applicable copyright and intellectual property laws, subject to any open-source licenses governing third-party libraries and blocklists.',
      ],
    ),
    LegalSection(
      id: 'ownership_content',
      title: '25. Ownership of Application Content',
      paragraphs: [
        'All proprietary SafeShield software assets remain the property of ${LegalConfig.legalEntityName}. Third-party open-source packages and domain blocklists remain the property of their respective authors under their stated licenses (MIT, BSD-3-Clause, Apache-2.0, GPL-3.0).',
      ],
    ),
    LegalSection(
      id: 'user_configs',
      title: '26. User-Generated Configurations',
      paragraphs: [
        'You retain ownership and full control over custom rules, notes, Focus schedules, and exported JSON/text files that you create on your device.',
      ],
    ),
    LegalSection(
      id: 'security_responsibilities',
      title: '27. Security Responsibilities',
      paragraphs: [
        'You are responsible for keeping your device lock screen secure, safeguarding any Strict Mode PIN, and installing SafeShield only from official or verified HTTPS sources.',
      ],
    ),
    LegalSection(
      id: 'disclaimer_warranties',
      title: '28. Disclaimer of Warranties',
      paragraphs: [
        'TO THE MAXIMUM EXTENT PERMITTED BY APPLICABLE LAW, AND WITHOUT EXCLUDING ANY NON-WAIVABLE STATUTORY CONSUMER RIGHTS, SAFESHIELD IS PROVIDED "AS IS" AND "AS AVAILABLE" WITHOUT WARRANTIES OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, OR 100% CONTENT BLOCKING ACCURACY.',
      ],
    ),
    LegalSection(
      id: 'limitation_liability',
      title: '29. Limitation of Liability',
      paragraphs: [
        'TO THE MAXIMUM EXTENT PERMITTED BY LAW (AND SUBJECT TO MANDATORY PROTECTIONS UNDER APPLICABLE CONSUMER PROTECTION STATUTES SUCH AS INDIA\'S CONSUMER PROTECTION ACT, 2019), WE SHALL NOT BE LIABLE FOR INDIRECT, INCIDENTAL, SPECIAL, OR CONSEQUENTIAL DAMAGES, LOSS OF DATA, OR THIRD-PARTY DNS/BLOCKLIST ERRORS OR OUTAGES.',
      ],
    ),
    LegalSection(
      id: 'indemnification',
      title: '30. Indemnification',
      paragraphs: [
        'To the extent permitted by applicable law, you agree to indemnify and hold harmless ${LegalConfig.legalEntityName} and its developers from claims arising directly out of your unlawful use of SafeShield, unauthorized installation on third-party devices, or breach of these Terms.',
      ],
    ),
    LegalSection(
      id: 'force_majeure',
      title: '31. Force Majeure',
      paragraphs: [
        'We are not liable for delays or interruptions caused by events beyond reasonable control, including upstream DNS outages, internet backbone failures, OS vendor changes, natural disasters, or governmental actions.',
      ],
    ),
    LegalSection(
      id: 'suspension_termination',
      title: '32. Suspension and Termination',
      paragraphs: [
        'You may stop using SafeShield and terminate these Terms at any time by disabling VPN protection and uninstalling the Application. Your license terminates automatically if you materially violate the Acceptable Use Policy.',
      ],
    ),
    LegalSection(
      id: 'changes_services',
      title: '33. Changes to Services',
      paragraphs: [
        'We may add, modify, or discontinue optional DNS providers, blocklist integrations, or features to maintain compatibility with Android policies and third-party service availability.',
      ],
    ),
    LegalSection(
      id: 'changes_terms',
      title: '34. Changes to Terms and Conditions',
      paragraphs: [
        'We may update these Terms periodically. Material updates will increment the Terms version number and display an in-app notice for review. Continued use after notice constitutes acceptance of the updated Terms.',
      ],
    ),
    LegalSection(
      id: 'governing_law',
      title: '35. Governing Law',
      paragraphs: [
        'These Terms are governed by ${LegalConfig.governingJurisdiction}, without prejudice to mandatory consumer protection laws applicable in your country of residence.',
      ],
    ),
    LegalSection(
      id: 'jurisdiction',
      title: '36. Jurisdiction',
      paragraphs: [
        'Subject to mandatory local consumer forum rights, any legal proceedings arising under these Terms shall be brought before the competent courts specified under ${LegalConfig.governingJurisdiction}.',
      ],
    ),
    LegalSection(
      id: 'dispute_resolution',
      title: '37. Dispute Resolution',
      paragraphs: [
        'Before initiating formal legal action, please contact ${LegalConfig.supportEmail} or ${LegalConfig.grievanceEmail} so we can attempt good-faith informal resolution within a reasonable timeframe.',
      ],
    ),
    LegalSection(
      id: 'severability',
      title: '38. Severability',
      paragraphs: [
        'If any provision of these Terms is held invalid or unenforceable by a court of competent jurisdiction, the remaining provisions shall remain in full force and effect.',
      ],
    ),
    LegalSection(
      id: 'waiver',
      title: '39. Waiver',
      paragraphs: [
        'Failure or delay in enforcing any right under these Terms does not constitute a waiver of that right.',
      ],
    ),
    LegalSection(
      id: 'entire_agreement',
      title: '40. Entire Agreement',
      paragraphs: [
        'These Terms, together with the Privacy Policy, VPN Usage Disclosure, Acceptable Use Policy, Content Filtering Disclaimer, Data Retention Policy, and Third-Party Services Disclosure, constitute the entire agreement between you and us regarding SafeShield.',
      ],
    ),
    LegalSection(
      id: 'contact',
      title: '41. Contact Information',
      paragraphs: [
        '• Support Email: ${LegalConfig.supportEmail}',
        '• Grievance Officer: ${LegalConfig.grievanceOfficerName} (${LegalConfig.grievanceEmail})',
        '• Website: ${LegalConfig.officialWebsite}',
      ],
    ),
    LegalSection(
      id: 'effective_date',
      title: '42. Effective Date',
      paragraphs: [
        'Effective Date: ${LegalConfig.effectiveDate}',
      ],
    ),
    LegalSection(
      id: 'last_updated',
      title: '43. Last Updated Date',
      paragraphs: [
        'Last Updated Date: ${LegalConfig.lastUpdatedDate}',
      ],
    ),
    LegalSection(
      id: 'version',
      title: '44. Document Version',
      paragraphs: [
        'Document Version: ${LegalConfig.termsVersion} (Professional Compliance Draft — Pending Developer Entity Details & Legal Counsel Review).',
      ],
    ),
  ];
}
