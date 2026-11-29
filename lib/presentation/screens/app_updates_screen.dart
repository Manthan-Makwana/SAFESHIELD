import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';

class AppUpdatesScreen extends ConsumerStatefulWidget {
  const AppUpdatesScreen({super.key});

  @override
  ConsumerState<AppUpdatesScreen> createState() => _AppUpdatesScreenState();
}

class _AppUpdatesScreenState extends ConsumerState<AppUpdatesScreen> {
  late final TextEditingController _urlCtrl;
  String? _urlError;

  static const String officialManifestUrl =
      'https://raw.githubusercontent.com/Manthan-Makwana/SAFESHIELD/main/version.json';

  static const String _manifestTemplate = '''{
  "latestVersionCode": 2,
  "latestVersionName": "1.1.0",
  "releaseNotes": "Improved filtering engine and updated default categories.",
  "mandatory": false,
  "publishedAt": "2026-12-01T10:00:00Z",
  "apkUrl": "https://github.com/Manthan-Makwana/SAFESHIELD/releases/download/v1.1.0/app-arm64-v8a-release.apk",
  "sha256": "<64-char-sha256-of-apk>",
  "abiUrls": {
    "arm64-v8a": "https://github.com/Manthan-Makwana/SAFESHIELD/releases/download/v1.1.0/app-arm64-v8a-release.apk",
    "armeabi-v7a": "https://github.com/Manthan-Makwana/SAFESHIELD/releases/download/v1.1.0/app-armeabi-v7a-release.apk",
    "x86_64": "https://github.com/Manthan-Makwana/SAFESHIELD/releases/download/v1.1.0/app-x86_64-release.apk"
  },
  "abiSha256": {
    "arm64-v8a": "<64-char-sha256-for-arm64>",
    "armeabi-v7a": "<64-char-sha256-for-armv7>",
    "x86_64": "<64-char-sha256-for-x86_64>"
  }
}''';

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(
      text: ref.read(appControllerProvider).settings.updateManifestUrl,
    );
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAndCheck() async {
    final raw = _urlCtrl.text.trim();
    if (raw.isNotEmpty && !raw.startsWith('https://')) {
      setState(() => _urlError = 'Update manifest URL must start with https://');
      return;
    }
    setState(() => _urlError = null);

    final settings = ref.read(appControllerProvider).settings;
    await ref.read(appControllerProvider.notifier).saveAppUpdateSettings(
          manifestUrl: raw,
          autoCheck: settings.autoCheckAppUpdates,
        );
    if (raw.isNotEmpty) {
      await ref.read(appControllerProvider.notifier).checkForAppUpdates(manual: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final cs = Theme.of(context).colorScheme;
    final info = state.runtimeInfo;
    final source = state.updateInstallSource;
    final check = state.availableUpdate;
    final manifest = check?.manifest;

    final lastCheckedLabel = source.lastCheckedMs > 0
        ? DateFormat.yMMMd().add_jm().format(
              DateTime.fromMillisecondsSinceEpoch(source.lastCheckedMs),
            )
        : 'Never checked';

    return Scaffold(
      appBar: AppBar(title: const Text('Software Updates')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.system_update_outlined, color: cs.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SafeShield v${info.versionName}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            'Build ${info.versionCode} • ABI ${source.primaryAbi} • ${source.isPlayStore ? "Google Play" : "Direct APK"}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Last checked: $lastCheckedLabel',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (state.updateStatusMessage != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      state.updateStatusMessage!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: cs.onSurface,
                          ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: state.isCheckingAppUpdate || state.isDownloadingAppUpdate
                        ? null
                        : _saveAndCheck,
                    icon: state.isCheckingAppUpdate
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.pureWhite,
                            ),
                          )
                        : const Icon(Icons.refresh_rounded),
                    label: Text(
                      state.isCheckingAppUpdate
                          ? 'Checking for Updates...'
                          : 'Check for Updates Now',
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (check != null && check.updateAvailable && manifest != null) ...[
            const SizedBox(height: 16),
            const SectionHeader(title: 'Available Update'),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StatusPill(
                        label: 'v${manifest.latestVersionName} (Build ${manifest.latestVersionCode})',
                        color: AppColors.emeraldGreen,
                        icon: Icons.new_releases_outlined,
                      ),
                      const SizedBox(width: 8),
                      if (manifest.mandatory)
                        const StatusPill(
                          label: 'Recommended',
                          color: AppColors.amberCaution,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Package target: ${manifest.selectedAbi} • HTTPS + SHA-256 + Signing verified',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (manifest.releaseNotes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'What\'s New',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      manifest.releaseNotes,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                  if (state.isDownloadingAppUpdate) ...[
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                      value: state.updateDownloadProgress > 0
                          ? state.updateDownloadProgress / 100.0
                          : null,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Downloading update... ${state.updateDownloadProgress}%',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (state.updateNeedsInstallPermission) ...[
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonal(
                            onPressed: () => ref
                                .read(appControllerProvider.notifier)
                                .openInstallPermissionSettings(),
                            child: const Text('Allow Install Permission'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => ref
                                .read(appControllerProvider.notifier)
                                .retryLaunchPendingInstaller(),
                            child: const Text('Install Now'),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: state.isDownloadingAppUpdate
                            ? null
                            : () => ref
                                .read(appControllerProvider.notifier)
                                .downloadAndInstallAppUpdate(),
                        icon: Icon(
                          source.isPlayStore
                              ? Icons.shop_outlined
                              : Icons.download_for_offline_outlined,
                        ),
                        label: Text(
                          source.isPlayStore
                              ? 'Update via Google Play'
                              : 'Download & Install Update',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          const SectionHeader(title: 'Global Update Channel & Notifications'),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Automatic Background Update Checks'),
                  subtitle: const Text(
                    'Checks every 12 hours via WorkManager and notifies users when a newer version is published.',
                  ),
                  value: state.settings.autoCheckAppUpdates,
                  onChanged: (v) async {
                    await ref.read(appControllerProvider.notifier).saveAppUpdateSettings(
                          manifestUrl: _urlCtrl.text.trim(),
                          autoCheck: v,
                        );
                  },
                ),
                const Divider(),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('update_manifest_url_field'),
                  controller: _urlCtrl,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: 'HTTPS Update Manifest URL (version.json)',
                    hintText: officialManifestUrl,
                    errorText: _urlError,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _saveAndCheck,
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: const Text('Save Update Channel'),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        _urlCtrl.text = officialManifestUrl;
                        _saveAndCheck();
                      },
                      icon: const Icon(Icons.restore_outlined, size: 18),
                      label: const Text('Use Official GitHub'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'How to Publish Updates Worldwide'),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Host a static version.json file on GitHub Releases, GitHub Pages, Cloudflare Pages, or any HTTPS server. SafeShield automatically verifies HTTPS, SHA-256 checksums, and matching signing certificates before installing.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(
                    _manifestTemplate,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: _manifestTemplate),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('version.json template copied.')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  label: const Text('Copy version.json Template'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
