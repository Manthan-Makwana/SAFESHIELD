import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/core/constants/category_catalog.dart';
import 'package:safeshield/domain/models/filter_category.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';
import 'package:safeshield/presentation/widgets/strict_mode_guard.dart';

class FiltersScreen extends ConsumerStatefulWidget {
  const FiltersScreen({super.key});

  @override
  ConsumerState<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends ConsumerState<FiltersScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardedAction(Future<void> Function() action) async {
    final unlocked = await ensureStrictModeUnlocked(context, ref);
    if (!unlocked) return;
    await action();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final cs = Theme.of(context).colorScheme;
    final filtered = state.categories.where((cat) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return cat.definition.name.toLowerCase().contains(q) ||
          cat.definition.description.toLowerCase().contains(q);
    }).toList();

    final defaultCats = filtered
        .where((c) => c.definition.group == CategoryGroup.defaultProtection)
        .toList();
    final optionalCats = filtered
        .where((c) => c.definition.group == CategoryGroup.optional)
        .toList();

    final allowCount =
        state.customRules.where((r) => r.type == CustomRuleType.allow).length;
    final blockCount =
        state.customRules.where((r) => r.type == CustomRuleType.block).length;
    final blockedAppsCount =
        state.appBlockRules.where((r) => r.enabled).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Filters'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'recommended') {
                await _guardedAction(() async {
                  await ref
                      .read(appControllerProvider.notifier)
                      .enableRecommendedProtection();
                });
              } else if (value == 'reset') {
                await _guardedAction(() async {
                  await ref
                      .read(appControllerProvider.notifier)
                      .resetCategoriesToRecommended();
                });
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'recommended',
                child: Text('Enable Recommended Protection'),
              ),
              PopupMenuItem(
                value: 'reset',
                child: Text('Reset to Recommended'),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              hintText: 'Search categories...',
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
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SectionCard(
                  onTap: () => context.push('/custom-rules?tab=block'),
                  child: Row(
                    children: [
                      Icon(Icons.block_rounded, color: AppColors.warningRed),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Custom Blocklist',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '$blockCount domains',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SectionCard(
                  onTap: () => context.push('/custom-rules?tab=allow'),
                  child: Row(
                    children: [
                      Icon(Icons.verified_outlined, color: AppColors.emeraldGreen),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Custom Allowlist',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '$allowCount domains',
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
          ),
          const SizedBox(height: 12),
          SectionCard(
            onTap: () => context.push('/app-blocker'),
            child: Row(
              children: [
                Icon(Icons.apps_outlined, color: cs.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'App Blocker (YouTube, Social & Games)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        blockedAppsCount == 0
                            ? 'Block specific installed apps by screen lock + DNS'
                            : '$blockedAppsCount ${blockedAppsCount == 1 ? "app" : "apps"} actively blocked',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _guardedAction(
                  () => ref
                      .read(appControllerProvider.notifier)
                      .enableRecommendedProtection(),
                ),
                icon: const Icon(Icons.shield_outlined, size: 18),
                label: const Text('Enable Recommended'),
              ),
              OutlinedButton.icon(
                onPressed: () => _guardedAction(
                  () => ref
                      .read(appControllerProvider.notifier)
                      .resetCategoriesToRecommended(),
                ),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset Defaults'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (defaultCats.isNotEmpty) ...[
            const SectionHeader(title: 'Default Protection Categories'),
            SectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < defaultCats.length; i++) ...[
                    _CategoryTile(
                      item: defaultCats[i],
                      onChanged: (enabled) {
                        HapticFeedback.selectionClick();
                        _guardedAction(
                          () => ref
                              .read(appControllerProvider.notifier)
                              .toggleCategory(defaultCats[i].definition.id, enabled),
                        );
                      },
                    ),
                    if (i < defaultCats.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],
          if (optionalCats.isNotEmpty) ...[
            const SectionHeader(title: 'Optional & Wellbeing Categories'),
            SectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < optionalCats.length; i++) ...[
                    _CategoryTile(
                      item: optionalCats[i],
                      onChanged: (enabled) {
                        HapticFeedback.selectionClick();
                        _guardedAction(
                          () => ref
                              .read(appControllerProvider.notifier)
                              .toggleCategory(optionalCats[i].definition.id, enabled),
                        );
                      },
                    ),
                    if (i < optionalCats.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
          ],
          if (defaultCats.isEmpty && optionalCats.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'No filtering categories match "$_query".',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.item,
    required this.onChanged,
  });

  final FilterCategoryState item;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final def = item.definition;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: item.enabled
                  ? cs.primary.withValues(alpha: 0.12)
                  : cs.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              def.icon,
              size: 20,
              color: item.enabled ? cs.primary : cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        def.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(def.description, style: Theme.of(context).textTheme.bodyMedium),
                if (def.caveat != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    def.caveat!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 11.5,
                          fontStyle: FontStyle.italic,
                        ),
                  ),
                ],
                if (item.blockedCount > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${item.blockedCount} blocked requests (30d)',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.emeraldGreen,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Switch(
            value: item.enabled,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
