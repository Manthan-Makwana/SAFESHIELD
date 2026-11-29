import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/core/constants/dns_providers.dart';
import 'package:safeshield/core/utils/domain_validator.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';
import 'package:safeshield/presentation/widgets/strict_mode_guard.dart';

class DnsSettingsScreen extends ConsumerStatefulWidget {
  const DnsSettingsScreen({super.key});

  @override
  ConsumerState<DnsSettingsScreen> createState() => _DnsSettingsScreenState();
}

class _DnsSettingsScreenState extends ConsumerState<DnsSettingsScreen> {
  late TextEditingController _primaryCtrl;
  late TextEditingController _secondaryCtrl;
  String? _customDnsError;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(appControllerProvider).settings;
    _primaryCtrl = TextEditingController(text: settings.customDnsPrimary);
    _secondaryCtrl = TextEditingController(text: settings.customDnsSecondary);
  }

  @override
  void dispose() {
    _primaryCtrl.dispose();
    _secondaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectProvider(String id) async {
    if (!await ensureStrictModeUnlocked(context, ref)) return;
    final settings = ref.read(appControllerProvider).settings;
    await ref
        .read(appControllerProvider.notifier)
        .updateSettings(settings.copyWith(dnsProviderId: id));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final settings = state.settings;
    final selectedProvider = DnsProviders.byId(settings.dnsProviderId);

    return Scaffold(
      appBar: AppBar(title: const Text('DNS & Blocklist Engine')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const SectionHeader(title: 'Upstream DNS Resolver'),
          SectionCard(
            padding: EdgeInsets.zero,
            child: RadioGroup<String>(
              groupValue: settings.dnsProviderId,
              onChanged: (v) {
                if (v != null) _selectProvider(v);
              },
              child: Column(
                children: [
                  for (var i = 0; i < DnsProviders.all.length; i++) ...[
                    RadioListTile<String>(
                      value: DnsProviders.all[i].id,
                      title: Text(DnsProviders.all[i].name),
                      subtitle: Text(
                        '${DnsProviders.all[i].subtitle}\n${DnsProviders.all[i].primaryAddress} / ${DnsProviders.all[i].secondaryAddress}',
                      ),
                      isThreeLine: true,
                    ),
                    if (i < DnsProviders.all.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
          ),
          if (settings.dnsProviderId == 'custom') ...[
            const SizedBox(height: 12),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _primaryCtrl,
                    decoration: InputDecoration(
                      labelText: 'Primary DNS IP',
                      hintText: '1.1.1.3',
                      errorText: _customDnsError,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _secondaryCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Secondary DNS IP (optional)',
                      hintText: '1.0.0.3',
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () async {
                      if (!await ensureStrictModeUnlocked(context, ref)) return;
                      final p = _primaryCtrl.text.trim();
                      final s = _secondaryCtrl.text.trim();
                      if (!DomainValidator.isValidIpLiteral(p) ||
                          (s.isNotEmpty && !DomainValidator.isValidIpLiteral(s))) {
                        setState(
                          () => _customDnsError = 'Enter valid IPv4 or IPv6 addresses.',
                        );
                        return;
                      }
                      setState(() => _customDnsError = null);
                      await ref.read(appControllerProvider.notifier).updateSettings(
                            settings.copyWith(
                              customDnsPrimary: p,
                              customDnsSecondary: s,
                            ),
                          );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Custom DNS addresses saved.')),
                        );
                      }
                    },
                    child: const Text('Save Custom DNS'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          const SectionHeader(title: 'Transport & Blocking Behavior'),
          SectionCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Encrypt Upstream DNS (DoH)'),
                  subtitle: Text(
                    selectedProvider.supportsDoh
                        ? 'Uses RFC 8484 DNS-over-HTTPS for allowed queries.'
                        : 'Not available for custom raw IP resolvers.',
                  ),
                  value: selectedProvider.supportsDoh && settings.useDoh,
                  onChanged: selectedProvider.supportsDoh
                      ? (v) async {
                          if (!await ensureStrictModeUnlocked(context, ref)) return;
                          await ref
                              .read(appControllerProvider.notifier)
                              .updateSettings(settings.copyWith(useDoh: v));
                        }
                      : null,
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Use NXDOMAIN Block Response'),
                  subtitle: const Text(
                    'Recommended. Returns instant domain-not-found instead of 0.0.0.0 sinkhole.',
                  ),
                  value: settings.useNxDomain,
                  onChanged: (v) async {
                    if (!await ensureStrictModeUnlocked(context, ref)) return;
                    await ref
                        .read(appControllerProvider.notifier)
                        .updateSettings(settings.copyWith(useNxDomain: v));
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Blocklist Updates & Sources'),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${state.blocklistMeta.totalDomains} Active Domains',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          state.blocklistMeta.lastUpdatedMs > 0
                              ? 'Last update: ${DateFormat.yMMMd().add_jm().format(DateTime.fromMillisecondsSinceEpoch(state.blocklistMeta.lastUpdatedMs))}'
                              : 'Using built-in offline baseline',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    FilledButton.tonal(
                      onPressed: state.isUpdatingBlocklists
                          ? null
                          : () async {
                              final res = await ref
                                  .read(appControllerProvider.notifier)
                                  .updateBlocklistsNow();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(res.message)),
                                );
                              }
                            },
                      child: state.isUpdatingBlocklists
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Refresh Now'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Update on Wi-Fi Only'),
                  subtitle: const Text(
                    'Schedules automatic 24-hour updates only on unmetered networks.',
                  ),
                  value: settings.autoUpdateWifiOnly,
                  onChanged: (v) => ref
                      .read(appControllerProvider.notifier)
                      .updateSettings(settings.copyWith(autoUpdateWifiOnly: v)),
                ),
                if (state.blocklistMeta.sources.isNotEmpty) ...[
                  const Divider(),
                  const SizedBox(height: 8),
                  ...state.blocklistMeta.sources.map(
                    (src) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Icon(
                            src.status == 'error'
                                ? Icons.warning_amber_rounded
                                : Icons.check_circle_outline,
                            size: 18,
                            color: src.status == 'error'
                                ? AppColors.amberCaution
                                : AppColors.emeraldGreen,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${src.sourceId} (${src.license})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  src.status == 'error'
                                      ? 'Cached fallback retained (${src.errorMessage ?? "network error"})'
                                      : '${src.domainCount} domains loaded',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
