# SafeShield Terms and Conditions (v2.1)

**Effective Date:** November 29, 2026  
**Last Updated:** November 29, 2026  
**Document Version:** 2.1

> **Draft Notice:** Replace `[...]` placeholders with verified developer/company details and have qualified counsel review prior to publication.

## 1. Introduction
These Terms and Conditions ("Terms") govern your download, installation, and use of the SafeShield mobile application (com.safeshield.safeshield) and associated legal/support pages at [OFFICIAL_WEBSITE_URL — e.g., https://safeshield.example.com], provided by [DEVELOPER_NAME — Placeholder Pending Developer Confirmation] / [LEGAL_ENTITY_NAME — Placeholder Pending Developer Confirmation] ("we", "us", or "our").

## 2. Acceptance of Terms
By checking the acceptance box during onboarding or by installing and using SafeShield, you confirm that you have read, understood, and agree to be bound by these Terms, and acknowledge our Privacy Policy and VPN Usage Disclosure.

If you do not agree to these Terms, do not activate SafeShield and uninstall the Application from your device.

## 3. Definitions
• "Application": The SafeShield Android software package, native Kotlin VPN/DNS engine, and bundled baseline domain lists.

• "Local VPN Filter": SafeShield's on-device Android VpnService DNS filtering component.

• "Custom Rules": Domain allowlist, blocklist, and Focus Mode configurations created by you on your device.

• "Upstream DNS Provider": The third-party or custom DNS resolver chosen by you in Settings.

## 4. User Eligibility
You must be legally capable of entering into a binding agreement under applicable laws in your jurisdiction, or be using a device configured and supervised by your parent or legal guardian.

## 5. Age Requirements
SafeShield is intended for adults, families, and parents/legal guardians managing household devices. Individuals under the age of majority (under 18 in India under the DPDP Act, 2023; under 13 in the United States under COPPA; or applicable local age threshold) may use a SafeShield-protected device only under parent/guardian supervision and authorization.

## 6. Description of Services
SafeShield provides offline-first, on-device DNS content filtering across 15 categories, custom allowlist/blocklist rules, DNS-level SafeSearch and YouTube Restricted Mode enforcement, Focus Mode timers and weekly schedules, Strict Mode PIN/biometric settings protection, local Activity statistics, HTTPS blocklist updates, and optional self-hosted APK update checks.

SafeShield is NOT a remote VPN proxy, IP-masking service, anonymity network, or antivirus scanner.

## 7. Application Usage License
We grant you a personal, limited, non-exclusive, non-transferable, revocable license to install and run SafeShield on compatible Android devices (Android 7.0 / API 24 and higher) solely for lawful personal, family, or authorized device-management purposes.

## 8. Authorized Device Usage
You may install and activate SafeShield only on devices that you own, lawfully control, or have explicit consent from the device owner or parent/guardian to configure.

## 9. User Responsibilities
You are responsible for selecting appropriate filtering categories, verifying critical websites via your Custom Allowlist, backing up exported custom rules if needed, and keeping your Android device operating system reasonably updated.

## 10. Acceptable Use
Your use of SafeShield must comply with our Acceptable Use Policy and all applicable local, national, and international laws.

## 11. Prohibited Activities
You must not: (a) install SafeShield covertly on another adult's device for unauthorized surveillance; (b) reverse-engineer or tamper with SafeShield's security verification to distribute Trojanized APKs; (c) abuse public third-party DNS resolvers or blocklist hosts with automated flooding; or (d) misrepresent SafeShield as an anonymity VPN or medical/therapeutic product.

## 12. VPN Service Functionality
SafeShield uses Android's VpnService API strictly to capture port-53 DNS lookups locally via a virtual TUN interface. Normal web, email, and messaging payloads bypass the TUN interface and travel directly over your Wi-Fi or mobile data connection.

## 13. Content Filtering Functionality
SafeShield evaluates normalized domain names locally using the deterministic precedence: Custom Allowlist > Custom Blocklist > Firefox DoH Canary > Focus Mode > Enabled Categories. Legitimate platforms are preserved unless explicitly restricted by you or listed under optional categories you turn on.

## 14. Website Blocking Limitations
DNS filtering cannot intercept Android Private DNS (DNS-over-TLS), browser-internal DNS-over-HTTPS (unless disabled or overridden), external VPNs/proxies, direct raw IP connections, or individual images/videos inside encrypted multi-purpose apps. SafeShield provides a separate Content Filtering Disclaimer detailing all technical limitations.

## 15. User-Configured Restrictions
You have full control over Optional categories (Social Media, Online Gaming, Dating, Ads, Trackers, Distractions), Custom Blocklist/Allowlist entries, temporary block durations, Focus schedules, and Strict Mode PIN locks.

## 16. Parental Control Responsibilities
Parents and guardians using SafeShield on family devices are responsible for configuring Android's Always-on VPN settings, explaining household rules appropriately, and exercising age-appropriate supervision. SafeShield cannot prevent OS-level uninstalls or factory resets.

## 17. Third-Party DNS Services
Allowed DNS queries are forwarded to your selected Upstream DNS Provider (Cloudflare Family, CleanBrowsing Family, AdGuard Family, Cloudflare Standard, Quad9, or Custom DNS). Those services are operated by independent third parties under their own terms and privacy policies.

## 18. Third-Party Websites and Services
SafeShield is not responsible for the content, availability, or safety of third-party websites you access or block, nor for external links referenced in open-source attributions.

## 19. Internet Connectivity Requirements
While local rule evaluation and cached DNS entries work offline, resolving uncached allowed domains, downloading remote blocklist updates, and checking optional app updates require an active internet connection.

## 20. Application Permissions
SafeShield requires Android VPN permission to filter device DNS traffic and optionally uses Notification, Biometric, Foreground Service, and (in direct APK builds only) Package Install permissions as explained in our Privacy Policy.

## 21. Service Availability
Because core filtering runs locally on your device, SafeShield remains operational even if external blocklist servers are temporarily unreachable, using your last valid local snapshot. However, availability of external upstream DNS resolvers and third-party blocklist mirrors is outside our control.

## 22. Application Maintenance
We may periodically release bug fixes, blocklist source adjustments, Android API compatibility updates, or security patches. We do not guarantee indefinite maintenance for deprecated Android OS versions.

## 23. Software Updates
Google Play installations receive updates through Google Play. Direct APK installations may check an HTTPS update manifest (when configured) and verify SHA-256 digests and matching signing certificates prior to installation.

## 24. Intellectual Property Rights
The SafeShield name, logo, geometric shield emblem, custom user interface, and original source code are protected by applicable copyright and intellectual property laws, subject to any open-source licenses governing third-party libraries and blocklists.

## 25. Ownership of Application Content
All proprietary SafeShield software assets remain the property of [LEGAL_ENTITY_NAME — Placeholder Pending Developer Confirmation]. Third-party open-source packages and domain blocklists remain the property of their respective authors under their stated licenses (MIT, BSD-3-Clause, Apache-2.0, GPL-3.0).

## 26. User-Generated Configurations
You retain ownership and full control over custom rules, notes, Focus schedules, and exported JSON/text files that you create on your device.

## 27. Security Responsibilities
You are responsible for keeping your device lock screen secure, safeguarding any Strict Mode PIN, and installing SafeShield only from official or verified HTTPS sources.

## 28. Disclaimer of Warranties
TO THE MAXIMUM EXTENT PERMITTED BY APPLICABLE LAW, AND WITHOUT EXCLUDING ANY NON-WAIVABLE STATUTORY CONSUMER RIGHTS, SAFESHIELD IS PROVIDED "AS IS" AND "AS AVAILABLE" WITHOUT WARRANTIES OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, OR 100% CONTENT BLOCKING ACCURACY.

## 29. Limitation of Liability
TO THE MAXIMUM EXTENT PERMITTED BY LAW (AND SUBJECT TO MANDATORY PROTECTIONS UNDER APPLICABLE CONSUMER PROTECTION STATUTES SUCH AS INDIA'S CONSUMER PROTECTION ACT, 2019), WE SHALL NOT BE LIABLE FOR INDIRECT, INCIDENTAL, SPECIAL, OR CONSEQUENTIAL DAMAGES, LOSS OF DATA, OR THIRD-PARTY DNS/BLOCKLIST ERRORS OR OUTAGES.

## 30. Indemnification
To the extent permitted by applicable law, you agree to indemnify and hold harmless [LEGAL_ENTITY_NAME — Placeholder Pending Developer Confirmation] and its developers from claims arising directly out of your unlawful use of SafeShield, unauthorized installation on third-party devices, or breach of these Terms.

## 31. Force Majeure
We are not liable for delays or interruptions caused by events beyond reasonable control, including upstream DNS outages, internet backbone failures, OS vendor changes, natural disasters, or governmental actions.

## 32. Suspension and Termination
You may stop using SafeShield and terminate these Terms at any time by disabling VPN protection and uninstalling the Application. Your license terminates automatically if you materially violate the Acceptable Use Policy.

## 33. Changes to Services
We may add, modify, or discontinue optional DNS providers, blocklist integrations, or features to maintain compatibility with Android policies and third-party service availability.

## 34. Changes to Terms and Conditions
We may update these Terms periodically. Material updates will increment the Terms version number and display an in-app notice for review. Continued use after notice constitutes acceptance of the updated Terms.

## 35. Governing Law
These Terms are governed by [GOVERNING_LAW_AND_JURISDICTION — e.g., Laws of India / Courts of Bengaluru, Karnataka], without prejudice to mandatory consumer protection laws applicable in your country of residence.

## 36. Jurisdiction
Subject to mandatory local consumer forum rights, any legal proceedings arising under these Terms shall be brought before the competent courts specified under [GOVERNING_LAW_AND_JURISDICTION — e.g., Laws of India / Courts of Bengaluru, Karnataka].

## 37. Dispute Resolution
Before initiating formal legal action, please contact [SUPPORT_EMAIL — Placeholder Pending Developer Confirmation] or [GRIEVANCE_EMAIL — Placeholder Pending Developer Confirmation] so we can attempt good-faith informal resolution within a reasonable timeframe.

## 38. Severability
If any provision of these Terms is held invalid or unenforceable by a court of competent jurisdiction, the remaining provisions shall remain in full force and effect.

## 39. Waiver
Failure or delay in enforcing any right under these Terms does not constitute a waiver of that right.

## 40. Entire Agreement
These Terms, together with the Privacy Policy, VPN Usage Disclosure, Acceptable Use Policy, Content Filtering Disclaimer, Data Retention Policy, and Third-Party Services Disclosure, constitute the entire agreement between you and us regarding SafeShield.

## 41. Contact Information
• Support Email: [SUPPORT_EMAIL — Placeholder Pending Developer Confirmation]

• Grievance Officer: [GRIEVANCE_OFFICER_NAME — Placeholder Pending Developer Confirmation] ([GRIEVANCE_EMAIL — Placeholder Pending Developer Confirmation])

• Website: [OFFICIAL_WEBSITE_URL — e.g., https://safeshield.example.com]

## 42. Effective Date
Effective Date: November 29, 2026

## 43. Last Updated Date
Last Updated Date: November 29, 2026

## 44. Document Version
Document Version: 2.1 (Professional Compliance Draft — Pending Developer Entity Details & Legal Counsel Review).

