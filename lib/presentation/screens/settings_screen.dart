import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:safeshield/core/constants/dns_providers.dart';
import 'package:safeshield/core/constants/legal_texts.dart';
import 'package:safeshield/core/l10n/app_localizations.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';
import 'package:safeshield/presentation/widgets/strict_mode_guard.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _guarded(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    final unlocked = await ensureStrictModeUnlocked(context, ref);
    if (!unlocked) return;
    await action();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final settings = state.settings;
    final dnsProvider = DnsProviders.byId(settings.dnsProviderId);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          const SectionHeader(title: 'Protection'),
          SectionCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.public_outlined),
                  title: const Text('DNS & Blocklists'),
                  subtitle: Text(
                    '${dnsProvider.name} • ${state.blocklistMeta.totalDomains} domains',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/dns-settings'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('Strict Protection Mode'),
                  subtitle: Text(
                    settings.strictModeEnabled
                        ? 'PIN lock active • Always-on VPN guidance'
                        : 'PIN lock, biometrics & Always-on VPN setup',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/strict-mode'),
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.search_outlined),
                  title: const Text('Google & Bing SafeSearch'),
                  subtitle: const Text(
                    'DNS-level SafeSearch VIP enforcement (reduces explicit results)',
                  ),
                  value: settings.safeSearchEnabled,
                  onChanged: (v) => _guarded(
                    context,
                    ref,
                    () => ref
                        .read(appControllerProvider.notifier)
                        .updateSettings(settings.copyWith(safeSearchEnabled: v)),
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.ondemand_video_outlined),
                  title: const Text('YouTube Restricted Mode'),
                  subtitle: const Text(
                    'Enforces YouTube Moderate Restricted DNS where supported',
                  ),
                  value: settings.youtubeRestrictedEnabled,
                  onChanged: (v) => _guarded(
                    context,
                    ref,
                    () => ref
                        .read(appControllerProvider.notifier)
                        .updateSettings(
                          settings.copyWith(youtubeRestrictedEnabled: v),
                        ),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.vpn_lock_outlined),
                  title: const Text('Always-on VPN System Settings'),
                  subtitle: const Text('Open Android VPN settings to lock SafeShield on'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => ref.read(vpnBridgeProvider).openVpnSettings(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Appearance'),
          SectionCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Theme',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(value: ThemeMode.system, label: Text('System')),
                            ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                            ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                          ],
                          selected: {settings.themeMode},
                          onSelectionChanged: (s) => ref
                              .read(appControllerProvider.notifier)
                              .setThemeMode(s.first),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.motion_photos_off_outlined),
                  title: const Text('Reduce Animations'),
                  subtitle: const Text('Minimizes pulse and transition motion'),
                  value: settings.reducedMotion,
                  onChanged: (v) => ref
                      .read(appControllerProvider.notifier)
                      .setReducedMotion(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Privacy'),
          SectionCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.history_toggle_off_outlined),
                  title: const Text('Detailed Domain Logging'),
                  subtitle: const Text(
                    'Off by default. Keeps recent blocked domain names locally.',
                  ),
                  value: settings.detailedLoggingEnabled,
                  onChanged: (v) => ref
                      .read(appControllerProvider.notifier)
                      .updateSettings(
                        settings.copyWith(detailedLoggingEnabled: v),
                      ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.auto_delete_outlined),
                  title: const Text('Data Retention Period'),
                  subtitle: Text('Keep activity data for ${settings.retentionDays} days'),
                  trailing: DropdownButton<int>(
                    value: settings.retentionDays,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 7, child: Text('7 days')),
                      DropdownMenuItem(value: 30, child: Text('30 days')),
                      DropdownMenuItem(value: 90, child: Text('90 days')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        ref.read(appControllerProvider.notifier).updateSettings(
                              settings.copyWith(retentionDays: v),
                            );
                      }
                    },
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.file_download_outlined),
                  title: const Text('Export Personal Data'),
                  subtitle: const Text('Save rules, preferences & summary as JSON'),
                  onTap: () async {
                    final ok = await ref
                        .read(appControllerProvider.notifier)
                        .exportPersonalData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok ? 'Personal data exported.' : 'Export cancelled.',
                          ),
                        ),
                      );
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_outlined),
                  title: const Text('Clear Activity History'),
                  subtitle: const Text('Delete all local statistics and logs'),
                  onTap: () async {
                    await ref
                        .read(appControllerProvider.notifier)
                        .clearActivityHistory();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Activity history cleared.')),
                      );
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.policy_outlined),
                  title: const Text('Legal & Privacy Center'),
                  subtitle: const Text(
                    'VPN disclosure, AUP, disclaimer, retention, third-party DNS & consent',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/legal?section=hub'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy'),
                  subtitle: const Text('Local processing, DPDP & GDPR disclosures'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/legal?section=privacy'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.gavel_outlined),
                  title: const Text('Terms & Conditions'),
                  subtitle: const Text('Usage terms, limitations & responsibilities'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/legal?section=terms'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Application'),
          SectionCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language_outlined),
                  title: const Text('Language'),
                  subtitle: Text(
                    AppLocalizations.languageNames[settings.languageCode] ?? 'English',
                  ),
                  trailing: DropdownButton<String>(
                    value: settings.languageCode,
                    underline: const SizedBox.shrink(),
                    items: AppLocalizations.languageNames.entries
                        .map(
                          (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                        )
                        .toList(),
                    onChanged: (code) {
                      if (code != null) {
                        ref
                            .read(appControllerProvider.notifier)
                            .setLanguageCode(code);
                      }
                    },
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_outlined),
                  title: const Text('Blocked Website Notifications'),
                  subtitle: const Text('Notify when a non-ad website is blocked'),
                  value: settings.blockedAlertsEnabled,
                  onChanged: (v) async {
                    if (v) {
                      await ref
                          .read(vpnBridgeProvider)
                          .requestNotificationPermission();
                    }
                    await ref.read(appControllerProvider.notifier).updateSettings(
                          settings.copyWith(blockedAlertsEnabled: v),
                        );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Help, Limitations & Troubleshooting'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/legal?section=limitations'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.code_outlined),
                  title: const Text('Open-Source Licenses'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'SafeShield',
                    applicationVersion: state.runtimeInfo.versionName,
                    applicationLegalese:
                        'Includes StevenBlack Hosts (MIT) and HaGeZi DNS Blocklists (GPL-3.0). See Open-Source Attribution for details.',
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Open-Source Blocklist Attribution'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/legal?section=licenses'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.slideshow_outlined),
                  title: const Text('Replay Onboarding Guide'),
                  onTap: () async {
                    await ref
                        .read(appControllerProvider.notifier)
                        .resetOnboarding();
                    if (context.mounted) context.go('/onboarding');
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.restore_outlined),
                  title: const Text('Reset Application Settings'),
                  subtitle: const Text('Restores recommended filters & preferences'),
                  onTap: () => _guarded(context, ref, () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Reset All Settings?'),
                        content: const Text(
                          'This restores default protection categories, DNS provider, and appearance settings. Custom rules remain intact.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await ref
                          .read(appControllerProvider.notifier)
                          .resetAllSettings();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Recommended settings restored.'),
                          ),
                        );
                      }
                    }
                  }),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.system_update_outlined),
                  title: const Text('Software Updates'),
                  subtitle: Text(
                    state.availableUpdate?.updateAvailable == true
                        ? 'Update available: v${state.availableUpdate!.manifest?.latestVersionName}'
                        : 'v${state.runtimeInfo.versionName} • Configure global update feed',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/app-updates'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.verified_outlined),
                  title: const Text('Application Version'),
                  subtitle: Text(
                    'v${state.runtimeInfo.versionName} (${state.runtimeInfo.versionCode}) • Android ${state.runtimeInfo.androidRelease}',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            LegalTexts.vpnDisclosure.trim(),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
