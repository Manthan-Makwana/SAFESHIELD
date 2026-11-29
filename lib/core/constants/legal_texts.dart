import 'package:safeshield/core/constants/legal_config.dart';
import 'package:safeshield/core/constants/legal_privacy_sections.dart';
import 'package:safeshield/core/constants/legal_specialized_sections.dart';
import 'package:safeshield/core/constants/legal_terms_sections.dart';

abstract final class LegalTexts {
  static String get privacyPolicy => _flattenSections(
        header:
            '${LegalConfig.appName} Privacy Policy (v${LegalPrivacySections.version})\n'
            'Effective Date: ${LegalPrivacySections.effectiveDate} | Last Updated: ${LegalPrivacySections.lastUpdatedDate}',
        sections: LegalPrivacySections.sections,
      );

  static String get termsAndConditions => _flattenSections(
        header:
            '${LegalConfig.appName} Terms and Conditions (v${LegalTermsSections.version})\n'
            'Effective Date: ${LegalTermsSections.effectiveDate} | Last Updated: ${LegalTermsSections.lastUpdatedDate}',
        sections: LegalTermsSections.sections,
      );

  static String get vpnDisclosure => flattenDoc(LegalSpecializedDocs.vpnDisclosure);

  static String flattenDoc(LegalDocumentSpec doc) => _flattenSections(
        header:
            '${LegalConfig.appName} — ${doc.title} (v${doc.version})\n'
            'Effective Date: ${LegalConfig.effectiveDate} | Last Updated: ${LegalConfig.lastUpdatedDate}',
        sections: doc.sections,
      );

  static String _flattenSections({
    required String header,
    required List<LegalSection> sections,
  }) {
    final buf = StringBuffer()
      ..writeln(header)
      ..writeln('=' * 52)
      ..writeln();
    for (final s in sections) {
      buf.writeln(s.title);
      buf.writeln('-' * s.title.length.clamp(8, 52));
      for (final p in s.paragraphs) {
        buf.writeln(p);
        buf.writeln();
      }
    }
    return buf.toString().trimRight();
  }

  static const String technicalLimitations = '''
Technical Limitations & Transparency

SafeShield prioritizes honest security engineering over exaggerated claims:
1. Encrypted DNS & Browsers: If Android Private DNS (DNS-over-TLS) is set to an external hostname in Android System Settings, or a browser forces its own internal DNS-over-HTTPS resolver, DNS queries may bypass local VPN port-53 filtering. SafeShield detects active Android Private DNS and alerts you on the Dashboard.
2. In-App Feeds & Encrypted Media: DNS filtering blocks entire domains (e.g., adult websites), not individual images or videos inside encrypted multi-purpose apps such as social networks or messaging apps.
3. Direct IP Connections & Proxies: Connections made directly to raw IP addresses without DNS resolution, or via external proxy apps/other VPNs, cannot be filtered by a DNS-only VPN.
4. Always-On & Device Reboot: Android allows only one active VPN at a time. Automatic startup after reboot requires enabling "Always-on VPN" for SafeShield in Android Settings → Network & Internet → VPN.
5. Uninstall & Factory Reset: Standard Android apps cannot and should not prevent device owners from uninstalling apps or performing factory resets.
6. SafeSearch & Restricted Mode: DNS-level SafeSearch (Google, Bing, DuckDuckGo) and YouTube Restricted Mode significantly reduce explicit results but cannot guarantee 100% removal of inappropriate content.
''';

  static const List<Map<String, String>> openSourceAttributions = [
    {
      'name': 'StevenBlack Unified Hosts',
      'license': 'MIT License',
      'description':
          'Publicly maintained hosts files for ads, malware, adult, gambling, and social domains.',
      'url': 'https://github.com/StevenBlack/hosts',
    },
    {
      'name': 'HaGeZi DNS Blocklists',
      'license': 'GPL-3.0 License',
      'description':
          'Threat Intelligence Feeds (TIF), NSFW, and Gambling domain blocklists fetched on-device.',
      'url': 'https://github.com/hagezi/dns-blocklists',
    },
    {
      'name': 'Flutter & Dart SDK',
      'license': 'BSD-3-Clause License',
      'description':
          'Cross-platform UI framework powering SafeShield presentation layers.',
      'url': 'https://flutter.dev',
    },
    {
      'name': 'Riverpod, GoRouter, sqflite, intl',
      'license': 'MIT / BSD-3-Clause',
      'description':
          'State management, declarative routing, local SQLite storage, and internationalization.',
      'url': 'https://pub.dev',
    },
    {
      'name': 'AndroidX WorkManager & Biometric',
      'license': 'Apache License 2.0',
      'description':
          'Battery-efficient background scheduling and Android biometric authentication.',
      'url': 'https://developer.android.com/jetpack',
    },
  ];
}
