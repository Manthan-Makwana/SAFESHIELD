import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/core/constants/legal_config.dart';
import 'package:safeshield/core/constants/legal_privacy_sections.dart';
import 'package:safeshield/core/constants/legal_specialized_sections.dart';
import 'package:safeshield/core/constants/legal_terms_sections.dart';
import 'package:safeshield/core/constants/legal_texts.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';

class LegalInfoScreen extends ConsumerStatefulWidget {
  const LegalInfoScreen({super.key, this.section = 'privacy'});
  final String section;

  @override
  ConsumerState<LegalInfoScreen> createState() => _LegalInfoScreenState();
}

class _LegalInfoScreenState extends ConsumerState<LegalInfoScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  String _query = '';

  @override
  void didUpdateWidget(covariant LegalInfoScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.section != widget.section) {
      _searchCtrl.clear();
      _query = '';
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    switch (widget.section) {
      case 'hub':
        return _buildHubView(context);
      case 'licenses':
        return _buildLicensesView(context);
      case 'limitations':
        return _buildLimitationsView(context);
      case 'consent':
        return _buildConsentStatusView(context);
      default:
        return _buildDocumentView(context);
    }
  }

  Widget _buildDocumentView(BuildContext context) {
    final specialized = LegalSpecializedDocs.byKey(widget.section);
    final isTerms = widget.section == 'terms';
    final isPrivacy = widget.section == 'privacy' || (specialized == null && !isTerms);

    final String title;
    final String versionLabel;
    final List<LegalSection> allSections;
    final String fullText;
    final String exportFileName;

    if (specialized != null) {
      title = specialized.title;
      versionLabel =
          'Version ${specialized.version} • Effective ${LegalConfig.effectiveDate}';
      allSections = specialized.sections;
      fullText = LegalTexts.flattenDoc(specialized);
      exportFileName = 'safeshield_${specialized.keyId}.txt';
    } else if (isTerms) {
      title = 'Terms & Conditions';
      versionLabel =
          'Version ${LegalTermsSections.version} • Effective ${LegalTermsSections.effectiveDate}';
      allSections = LegalTermsSections.sections;
      fullText = LegalTexts.termsAndConditions;
      exportFileName = 'safeshield_terms_and_conditions.txt';
    } else {
      title = 'Privacy Policy';
      versionLabel =
          'Version ${LegalPrivacySections.version} • Effective ${LegalPrivacySections.effectiveDate}';
      allSections = LegalPrivacySections.sections;
      fullText = LegalTexts.privacyPolicy;
      exportFileName = 'safeshield_privacy_policy.txt';
    }

    final filtered = _query.isEmpty
        ? allSections
        : allSections.where((s) {
            final q = _query.toLowerCase();
            return s.title.toLowerCase().contains(q) ||
                s.paragraphs.any((p) => p.toLowerCase().contains(q));
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Copy full text',
            icon: const Icon(Icons.copy_outlined),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: fullText));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$title copied to clipboard.')),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Save to file',
            icon: const Icon(Icons.download_outlined),
            onPressed: () async {
              final ok = await ref
                  .read(vpnBridgeProvider)
                  .exportTextFile(exportFileName, fullText);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok ? 'Saved $exportFileName.' : 'Save cancelled.'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusPill(
                  label: versionLabel,
                  color: AppColors.emeraldGreen,
                  icon: Icons.verified_outlined,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search $title...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                ),
                if (_query.isEmpty && (isPrivacy || isTerms) && allSections.length > 6) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: allSections.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (ctx, i) {
                        final shortTitle = allSections[i].title;
                        return ActionChip(
                          label: Text(
                            shortTitle.length > 26
                                ? '${shortTitle.substring(0, 24)}…'
                                : shortTitle,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          onPressed: () {
                            final estOffset = (i * 220.0).clamp(
                              0.0,
                              _scrollCtrl.position.maxScrollExtent,
                            );
                            _scrollCtrl.animateTo(
                              estOffset,
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      'No sections match "$_query".',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  )
                : ListView.separated(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final sec = filtered[index];
                      return SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sec.title,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                            ),
                            const SizedBox(height: 10),
                            for (var i = 0; i < sec.paragraphs.length; i++) ...[
                              SelectableText(
                                sec.paragraphs[i],
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              if (i < sec.paragraphs.length - 1)
                                const SizedBox(height: 8),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHubView(BuildContext context) {
    final entries = <({String section, String title, String subtitle, IconData icon})>[
      (
        section: 'privacy',
        title: 'Privacy Policy',
        subtitle: '34 sections covering local processing, DNS, DPDP & GDPR',
        icon: Icons.privacy_tip_outlined,
      ),
      (
        section: 'terms',
        title: 'Terms & Conditions',
        subtitle: '44 sections covering license, usage, liability & law',
        icon: Icons.gavel_outlined,
      ),
      (
        section: 'vpn',
        title: 'VPN Usage & Network Filtering Disclosure',
        subtitle: 'How Android VpnService works locally without remote VPNs',
        icon: Icons.vpn_lock_outlined,
      ),
      (
        section: 'aup',
        title: 'Acceptable Use Policy',
        subtitle: 'Authorized personal, parental & device management rules',
        icon: Icons.verified_user_outlined,
      ),
      (
        section: 'disclaimer',
        title: 'Content Filtering & Protection Disclaimer',
        subtitle: 'Known DNS, encrypted media & OS filtering limitations',
        icon: Icons.info_outline,
      ),
      (
        section: 'retention',
        title: 'Data Retention & Deletion Policy',
        subtitle: 'Local storage timelines, automatic pruning & erasure',
        icon: Icons.auto_delete_outlined,
      ),
      (
        section: 'children',
        title: 'Children\'s Privacy & Parental Consent Policy',
        subtitle: 'Audience scope, guardian supervision & zero child tracking',
        icon: Icons.family_restroom_outlined,
      ),
      (
        section: 'third_party',
        title: 'Third-Party Services & DNS Providers',
        subtitle: 'Cloudflare, CleanBrowsing, AdGuard, Quad9 & blocklist links',
        icon: Icons.dns_outlined,
      ),
      (
        section: 'security',
        title: 'Security & Vulnerability Disclosure Policy',
        subtitle: 'Implemented cryptography & responsible disclosure path',
        icon: Icons.security_outlined,
      ),
      (
        section: 'licenses',
        title: 'Open-Source Software & Blocklist Licenses',
        subtitle: 'StevenBlack (MIT), HaGeZi (GPL-3.0) & Flutter packages',
        icon: Icons.code_outlined,
      ),
      (
        section: 'consent',
        title: 'Consent Records & Grievance Contact',
        subtitle: 'View accepted policy versions, timestamps & withdraw consent',
        icon: Icons.fact_check_outlined,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Legal & Privacy Center')),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (ctx, i) {
          final item = entries[i];
          return SectionCard(
            onTap: () => context.push('/legal?section=${item.section}'),
            child: Row(
              children: [
                Icon(item.icon, color: Theme.of(ctx).colorScheme.primary),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: Theme.of(ctx).textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(item.subtitle, style: Theme.of(ctx).textTheme.bodyMedium),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildConsentStatusView(BuildContext context) {
    final settings = ref.watch(appControllerProvider).settings;
    String fmtTs(int? ms) => ms == null
        ? 'Not recorded'
        : DateFormat.yMMMd().add_jm().format(DateTime.fromMillisecondsSinceEpoch(ms));

    return Scaffold(
      appBar: AppBar(title: const Text('Consent & Grievance Information')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recorded Policy Acknowledgements',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                _ConsentRow(
                  label: 'Privacy Policy',
                  version: settings.acknowledgedPrivacyVersion.isEmpty
                      ? 'Pending'
                      : 'v${settings.acknowledgedPrivacyVersion}',
                  timestamp: fmtTs(settings.acknowledgedPrivacyAtMs),
                ),
                const Divider(height: 20),
                _ConsentRow(
                  label: 'Terms & Conditions',
                  version: settings.acceptedTermsVersion.isEmpty
                      ? 'Pending'
                      : 'v${settings.acceptedTermsVersion}',
                  timestamp: fmtTs(settings.acceptedTermsAtMs),
                ),
                const Divider(height: 20),
                _ConsentRow(
                  label: 'VPN Usage Disclosure',
                  version: settings.acceptedVpnDisclosureVersion.isEmpty
                      ? 'Pending'
                      : 'v${settings.acceptedVpnDisclosureVersion}',
                  timestamp: fmtTs(settings.acceptedVpnDisclosureAtMs),
                ),
                const Divider(height: 20),
                _ConsentRow(
                  label: 'Optional Detailed Domain Logging',
                  version: settings.detailedLoggingEnabled ? 'Opted In' : 'Off (Default)',
                  timestamp: settings.detailedLoggingEnabled
                      ? fmtTs(settings.detailedLoggingConsentAtMs)
                      : 'Withdrawn / Inactive',
                ),
                if (settings.detailedLoggingEnabled) ...[
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: () {
                      ref.read(appControllerProvider.notifier).updateSettings(
                            settings.copyWith(detailedLoggingEnabled: false),
                          );
                    },
                    child: const Text('Withdraw Detailed Logging Consent'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Grievance Officer & Developer Contact',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                SelectableText(
                  'Developer: ${LegalConfig.developerName}\n'
                  'Legal Entity: ${LegalConfig.legalEntityName}\n'
                  'Support: ${LegalConfig.supportEmail}\n'
                  'Privacy: ${LegalConfig.privacyEmail}\n'
                  'Grievance Officer: ${LegalConfig.grievanceOfficerName}\n'
                  'Grievance Email: ${LegalConfig.grievanceEmail}\n'
                  'Security: ${LegalConfig.securityEmail}\n'
                  'Website: ${LegalConfig.officialWebsite}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLimitationsView(BuildContext context) {
    final body =
        '${LegalTexts.vpnDisclosure}\n\n${LegalTexts.technicalLimitations}\n\nTroubleshooting Checklist:\n'
        '• If websites appear unfiltered: open Android Settings → Network & Internet → Private DNS and set it to Automatic or Off.\n'
        '• If Firefox uses its own DNS: SafeShield responds NXDOMAIN to use-application-dns.net, or disable DNS-over-HTTPS in Firefox settings.\n'
        '• If protection stops after reboot: enable Always-on VPN for SafeShield in Android VPN settings.\n'
        '• If a legitimate website is blocked: open Filters → Custom Allowlist and add the domain.';

    return Scaffold(
      appBar: AppBar(title: const Text('Help, Limitations & Troubleshooting')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: SectionCard(
          child: SelectableText(
            body,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }

  Widget _buildLicensesView(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Open-Source Blocklists & Licenses')),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: LegalTexts.openSourceAttributions.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = LegalTexts.openSourceAttributions[index];
          return SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name'] ?? '',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  item['license'] ?? '',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item['description'] ?? '',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 6),
                SelectableText(
                  item['url'] ?? '',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ConsentRow extends StatelessWidget {
  const _ConsentRow({
    required this.label,
    required this.version,
    required this.timestamp,
  });

  final String label;
  final String version;
  final String timestamp;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(timestamp, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
        StatusPill(label: version, color: AppColors.electricBlue),
      ],
    );
  }
}
