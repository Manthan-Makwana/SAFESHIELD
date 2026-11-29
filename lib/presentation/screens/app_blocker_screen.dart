import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:safeshield/core/constants/app_block_catalog.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/core/utils/domain_validator.dart';
import 'package:safeshield/domain/models/app_block_rule.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';
import 'package:safeshield/presentation/widgets/strict_mode_guard.dart';

class AppBlockerScreen extends ConsumerStatefulWidget {
  const AppBlockerScreen({super.key, this.initialFilter = 'all'});

  final String initialFilter;

  @override
  ConsumerState<AppBlockerScreen> createState() => _AppBlockerScreenState();
}

class _AppBlockerScreenState extends ConsumerState<AppBlockerScreen>
    with WidgetsBindingObserver {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  late String _filter; // 'all' | 'always' | 'focus'
  bool _showSystemApps = false;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter == 'focus'
        ? 'focus'
        : (widget.initialFilter == 'always' ? 'always' : 'all');
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(appControllerProvider.notifier).refreshInstalledApps();
      ref.read(appControllerProvider.notifier).refreshAppBlockerPermissions();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.read(appControllerProvider.notifier).refreshAppBlockerPermissions();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _guarded(Future<void> Function() action) async {
    final unlocked = await ensureStrictModeUnlocked(context, ref);
    if (!unlocked) return;
    await action();
  }

  Future<void> _editRuleSheet({
    required String packageName,
    required String appName,
    AppBlockRule? existing,
  }) async {
    final preset = AppBlockCatalog.byPackage[packageName];
    var enabled = existing?.enabled ?? true;
    var scope = existing?.scope ??
        (_filter == 'focus' ? AppBlockScope.focusOnly : AppBlockScope.always);
    var blockLaunch = existing?.blockLaunch ?? true;
    var blockNetwork = existing?.blockNetwork ?? (preset != null || (existing?.domains.isNotEmpty ?? false));
    final domainsCtrl = TextEditingController(
      text: (existing != null && existing.domains.isNotEmpty
              ? existing.domains
              : (preset?.domains ?? const []))
          .join(', '),
    );

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              6,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(appName, style: Theme.of(ctx).textTheme.titleLarge),
                  Text(packageName, style: Theme.of(ctx).textTheme.bodySmall),
                  const SizedBox(height: 14),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Rule Enabled'),
                    value: enabled,
                    onChanged: (v) => setSheetState(() => enabled = v),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text(
                    'When to Block',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<AppBlockScope>(
                    segments: const [
                      ButtonSegment(
                        value: AppBlockScope.always,
                        label: Text('Always Blocked'),
                        icon: Icon(Icons.lock_outline, size: 16),
                      ),
                      ButtonSegment(
                        value: AppBlockScope.focusOnly,
                        label: Text('Focus Only'),
                        icon: Icon(Icons.timer_outlined, size: 16),
                      ),
                    ],
                    selected: {scope},
                    onSelectionChanged: (s) => setSheetState(() => scope = s.first),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Screen Lock on App Open (Option 2)'),
                    subtitle: const Text(
                      'Immediately locks the app screen when opened (requires Usage Access & Display Over Other Apps).',
                    ),
                    value: blockLaunch,
                    onChanged: (v) => setSheetState(() => blockLaunch = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('DNS Network Shield (Option 1)'),
                    subtitle: Text(
                      preset != null
                          ? 'Automatically blocks ${preset.domains.length} known ${preset.appName} domains & video CDNs via SafeShield VPN.'
                          : 'Blocks any domains listed below while SafeShield VPN is active.',
                    ),
                    value: blockNetwork,
                    onChanged: (v) => setSheetState(() => blockNetwork = v),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: domainsCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'App Domains (comma-separated, optional)',
                      hintText: 'youtube.com, youtu.be, googlevideo.com',
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (existing != null) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              await ref
                                  .read(appControllerProvider.notifier)
                                  .deleteAppBlockRule(packageName);
                              if (ctx.mounted) Navigator.of(ctx).pop(false);
                            },
                            child: const Text('Remove'),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Save App Rule'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    final parsedDomains = domainsCtrl.text
        .split(RegExp(r'[\s,;]+'))
        .map(DomainValidator.normalize)
        .whereType<String>()
        .toSet()
        .toList();
    domainsCtrl.dispose();

    if (saved == true) {
      await _guarded(() async {
        await ref.read(appControllerProvider.notifier).saveAppBlockRule(
              AppBlockRule(
                packageName: packageName,
                appName: appName,
                scope: scope,
                blockLaunch: blockLaunch,
                blockNetwork: blockNetwork,
                domains: parsedDomains,
                enabled: enabled,
                createdAtMs:
                    existing?.createdAtMs ?? DateTime.now().millisecondsSinceEpoch,
              ),
            );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final cs = Theme.of(context).colorScheme;
    final perms = state.appBlockerPermissions;

    final rulesByPkg = {
      for (final r in state.appBlockRules) r.packageName: r,
    };
    final installedByPkg = {
      for (final a in state.installedApps) a.packageName: a,
    };

    // Build combined list: all configured rules + detected installed apps
    final combinedMap = <String, InstalledAppInfo>{
      for (final r in state.appBlockRules)
        r.packageName: InstalledAppInfo(
          packageName: r.packageName,
          appName: r.appName,
          isSystemApp: installedByPkg[r.packageName]?.isSystemApp ?? false,
        ),
      for (final app in state.installedApps) app.packageName: app,
    };

    final entries = combinedMap.values.where((app) {
      final rule = rulesByPkg[app.packageName];
      if (!_showSystemApps && app.isSystemApp && rule == null) return false;
      if (_filter == 'always' &&
          (rule == null || !rule.enabled || rule.scope != AppBlockScope.always)) {
        return false;
      }
      if (_filter == 'focus' &&
          (rule == null ||
              !rule.enabled ||
              rule.scope != AppBlockScope.focusOnly)) {
        return false;
      }
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return app.appName.toLowerCase().contains(q) ||
            app.packageName.toLowerCase().contains(q);
      }
      return true;
    }).toList()
      ..sort((a, b) {
        final aEnabled = rulesByPkg[a.packageName]?.enabled == true;
        final bEnabled = rulesByPkg[b.packageName]?.enabled == true;
        if (aEnabled != bEnabled) return aEnabled ? -1 : 1;
        return a.appName.toLowerCase().compareTo(b.appName.toLowerCase());
      });

    // Show popular presets that are installed first (or fallback to core presets so UI stays helpful)
    final installedPresets = AppBlockCatalog.presets
        .where((p) => installedByPkg.containsKey(p.packageName))
        .toList();
    final quickPresets = installedPresets.isNotEmpty
        ? installedPresets
        : AppBlockCatalog.presets.take(8).toList();

    final needsLaunchPermissions =
        state.appBlockRules.any((r) => r.enabled && r.blockLaunch) &&
            !perms.isReadyForLaunchBlocking;

    return Scaffold(
      appBar: AppBar(
        title: const Text('App Blocker'),
        actions: [
          IconButton(
            tooltip: 'Refresh Installed Apps',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(appControllerProvider.notifier).refreshInstalledApps();
              ref.read(appControllerProvider.notifier).refreshAppBlockerPermissions();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      perms.isReadyForLaunchBlocking
                          ? Icons.verified_user_outlined
                          : Icons.shield_outlined,
                      color: perms.isReadyForLaunchBlocking
                          ? AppColors.emeraldGreen
                          : AppColors.amberCaution,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Dual App Protection (DNS + Screen Lock)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'SafeShield blocks chosen apps both at the DNS network level (VPN Shield) and instantly when opened on-device.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                _PermissionStatusRow(
                  label: '1. Usage Access (detect opened app)',
                  granted: perms.hasUsageAccess,
                  onGrant: () => ref
                      .read(appControllerProvider.notifier)
                      .openUsageAccessSettings(),
                ),
                const SizedBox(height: 8),
                _PermissionStatusRow(
                  label: '2. Display Over Other Apps (show lock screen)',
                  granted: perms.hasOverlayPermission,
                  onGrant: () => ref
                      .read(appControllerProvider.notifier)
                      .openOverlayPermissionSettings(),
                ),
                if (needsLaunchPermissions) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Grant both permissions above so SafeShield locks blocked apps immediately when opened.',
                    style: TextStyle(
                      color: AppColors.amberCaution,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(
            title: installedPresets.isNotEmpty
                ? 'Detected Popular Apps'
                : 'Popular App Presets',
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: quickPresets.map((preset) {
              final rule = rulesByPkg[preset.packageName];
              final active = rule != null && rule.enabled;
              return FilterChip(
                key: ValueKey('preset_chip_${preset.packageName}'),
                selected: active,
                label: Text(preset.appName),
                avatar: Icon(
                  active ? Icons.block_rounded : Icons.apps_outlined,
                  size: 16,
                ),
                onSelected: (_) => _guarded(
                  () => ref
                      .read(appControllerProvider.notifier)
                      .quickTogglePresetApp(preset),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Installed Apps & Custom Rules'),
          TextField(
            key: const ValueKey('app_blocker_search_field'),
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              hintText: 'Search installed apps (e.g. YouTube, Instagram)...',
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('All')),
                    ButtonSegment(value: 'always', label: Text('Always')),
                    ButtonSegment(value: 'focus', label: Text('Focus')),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (s) => setState(() => _filter = s.first),
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show system apps'),
            value: _showSystemApps,
            onChanged: (v) => setState(() => _showSystemApps = v),
          ),
          const SizedBox(height: 6),
          if (entries.isEmpty)
            SectionCard(
              child: Text(
                state.installedApps.isEmpty
                    ? 'No matching apps found. Tap a popular preset chip above to block an app right away.'
                    : 'No apps match your current filter or search.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          else
            SectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < entries.length; i++) ...[
                    _InstalledAppTile(
                      app: entries[i],
                      rule: rulesByPkg[entries[i].packageName],
                      preset: AppBlockCatalog.byPackage[entries[i].packageName],
                      onTap: () => _editRuleSheet(
                        packageName: entries[i].packageName,
                        appName: entries[i].appName,
                        existing: rulesByPkg[entries[i].packageName],
                      ),
                      onToggle: (enabled) => _guarded(() async {
                        final app = entries[i];
                        final existing = rulesByPkg[app.packageName];
                        final preset = AppBlockCatalog.byPackage[app.packageName];
                        if (existing != null) {
                          await ref
                              .read(appControllerProvider.notifier)
                              .saveAppBlockRule(existing.copyWith(enabled: enabled));
                        } else if (enabled) {
                          await ref
                              .read(appControllerProvider.notifier)
                              .saveAppBlockRule(
                                AppBlockRule(
                                  packageName: app.packageName,
                                  appName: app.appName,
                                  scope: _filter == 'focus'
                                      ? AppBlockScope.focusOnly
                                      : AppBlockScope.always,
                                  blockLaunch: true,
                                  blockNetwork: preset != null,
                                  domains: preset?.domains ?? const [],
                                  enabled: true,
                                  createdAtMs:
                                      DateTime.now().millisecondsSinceEpoch,
                                ),
                              );
                        }
                      }),
                    ),
                    if (i < entries.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'Privacy Guarantee: App scanning and foreground app checks happen 100% locally on your device. SafeShield never uploads your installed apps or app usage to any server.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionStatusRow extends StatelessWidget {
  const _PermissionStatusRow({
    required this.label,
    required this.granted,
    required this.onGrant,
  });

  final String label;
  final bool granted;
  final VoidCallback onGrant;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          granted ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 18,
          color: granted ? AppColors.emeraldGreen : AppColors.amberCaution,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        if (granted)
          const Text(
            'Granted',
            style: TextStyle(
              color: AppColors.emeraldGreen,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          )
        else
          TextButton(
            onPressed: onGrant,
            child: const Text('Grant'),
          ),
      ],
    );
  }
}

class _InstalledAppTile extends StatelessWidget {
  const _InstalledAppTile({
    required this.app,
    required this.rule,
    required this.preset,
    required this.onTap,
    required this.onToggle,
  });

  final InstalledAppInfo app;
  final AppBlockRule? rule;
  final AppCatalogPreset? preset;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final active = rule != null && rule!.enabled;
    final subtitleParts = <String>[
      if (active)
        '${rule!.scope.label} • ${[
          if (rule!.blockLaunch) 'Screen Lock',
          if (rule!.blockNetwork) 'DNS Shield',
        ].join(' + ')}'
      else if (preset != null)
        '${preset!.categoryLabel} • Auto-DNS + Screen Lock ready'
      else
        app.packageName,
    ];

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: active
            ? AppColors.warningRed.withValues(alpha: 0.14)
            : Theme.of(context).colorScheme.surfaceContainer,
        child: Icon(
          active ? Icons.lock_rounded : Icons.apps_outlined,
          color: active
              ? AppColors.warningRed
              : Theme.of(context).colorScheme.onSurfaceVariant,
          size: 20,
        ),
      ),
      title: Text(app.appName),
      subtitle: Text(
        subtitleParts.first,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Switch(
        value: active,
        onChanged: onToggle,
      ),
    );
  }
}
