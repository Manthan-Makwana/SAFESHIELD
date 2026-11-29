import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/core/constants/category_catalog.dart';
import 'package:safeshield/domain/models/filter_category.dart';
import 'package:safeshield/domain/models/vpn_status.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/activity_chart.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  int _chartDays = 7;

  String _formatTotalDuration(int seconds) {
    if (seconds <= 0) return '0m';
    final hours = seconds ~/ 3600;
    final mins = (seconds % 3600) ~/ 60;
    if (hours > 0) return '${hours}h ${mins}m';
    return '${mins}m';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final analytics = state.analytics;
    final cs = Theme.of(context).colorScheme;
    final hasAnyData = analytics.monthBlocked > 0 ||
        analytics.sessions.isNotEmpty ||
        analytics.recentEvents.isNotEmpty;

    final series = _chartDays == 7 && analytics.dailySeries.length > 7
        ? analytics.dailySeries.sublist(analytics.dailySeries.length - 7)
        : analytics.dailySeries;

    final sortedCategories = analytics.categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                ref.read(appControllerProvider.notifier).refreshAnalytics(),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'clear') {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear Activity Data?'),
                    content: const Text(
                      'This permanently deletes blocked request statistics, session history, and detailed logs from this device.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Clear All'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await ref
                      .read(appControllerProvider.notifier)
                      .clearActivityHistory();
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'clear',
                child: Text('Clear Activity Data'),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(appControllerProvider.notifier).refreshAnalytics(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'Today',
                    value: '${analytics.todayBlocked}',
                    subtitle: 'DNS blocks',
                    accent: AppColors.emeraldGreen,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    label: '7 Days',
                    value: '${analytics.weekBlocked}',
                    subtitle: 'DNS blocks',
                    accent: AppColors.electricBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    label: '30 Days',
                    value: '${analytics.monthBlocked}',
                    subtitle: 'DNS blocks',
                    accent: AppColors.slateGrey,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!hasAnyData)
              SectionCard(
                padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
                child: Column(
                  children: [
                    Icon(
                      Icons.insights_outlined,
                      size: 48,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'No protection activity recorded yet',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'SafeShield displays real blocked DNS requests and VPN sessions here once protection is active. No placeholder data is shown.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              )
            else ...[
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Blocked DNS Requests',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        SegmentedButton<int>(
                          segments: const [
                            ButtonSegment(value: 7, label: Text('7D')),
                            ButtonSegment(value: 30, label: Text('30D')),
                          ],
                          selected: {_chartDays},
                          onSelectionChanged: (s) =>
                              setState(() => _chartDays = s.first),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Counts individual blocked DNS queries, not unique visited sites.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    if (series.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'No blocked requests in this window.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      )
                    else
                      ActivityBarChart(
                        points: series,
                        reduceMotion: state.settings.reducedMotion,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (sortedCategories.isNotEmpty) ...[
                const SectionHeader(title: 'Category Breakdown (30 Days)'),
                SectionCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < sortedCategories.length; i++) ...[
                        _CategoryBreakdownRow(
                          categoryId: sortedCategories[i].key,
                          count: sortedCategories[i].value,
                          maxCount: sortedCategories.first.value,
                        ),
                        if (i < sortedCategories.length - 1)
                          const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              const SectionHeader(title: 'Protection History'),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recorded Session Time',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          _formatTotalDuration(analytics.totalSessionSeconds),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.emeraldGreen,
                          ),
                        ),
                      ],
                    ),
                    if (analytics.sessions.isEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Completed VPN sessions appear here when protection is paused or restarted.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      const Divider(),
                      ...analytics.sessions.take(5).map((s) => _SessionRow(session: s)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            const SectionHeader(title: 'Recent Blocked Events (Privacy Opt-In)'),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Detailed Domain Logging'),
                    subtitle: const Text(
                      'Disabled by default. Stores recent blocked domains locally on this device only.',
                    ),
                    value: state.settings.detailedLoggingEnabled,
                    onChanged: (v) {
                      ref.read(appControllerProvider.notifier).updateSettings(
                            state.settings.copyWith(detailedLoggingEnabled: v),
                          );
                    },
                  ),
                  if (state.settings.detailedLoggingEnabled) ...[
                    const Divider(),
                    if (analytics.recentEvents.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'No detailed blocked events logged yet.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      )
                    else
                      ...analytics.recentEvents.take(25).map(
                            (ev) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              title: Text(ev.domain),
                              subtitle: Text(
                                '${CategoryCatalog.displayNameFor(ev.categoryId)} • ${DateFormat.MMMd().add_jms().format(DateTime.fromMillisecondsSinceEpoch(ev.timestampMs))}',
                              ),
                              trailing: IconButton(
                                tooltip: 'Allow this domain',
                                icon: const Icon(Icons.add_task_outlined, size: 18),
                                onPressed: () async {
                                  final res = await ref
                                      .read(appControllerProvider.notifier)
                                      .addCustomRule(
                                        rawDomain: ev.domain,
                                        type: CustomRuleType.allow,
                                      );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(res.message)),
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accent,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
          Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _CategoryBreakdownRow extends StatelessWidget {
  const _CategoryBreakdownRow({
    required this.categoryId,
    required this.count,
    required this.maxCount,
  });

  final String categoryId;
  final int count;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    final ratio = maxCount > 0 ? (count / maxCount).clamp(0.05, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                CategoryCatalog.displayNameFor(categoryId),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            Text(
              '$count',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
            color: AppColors.electricBlue,
          ),
        ),
      ],
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session});
  final VpnSessionRecord session;

  @override
  Widget build(BuildContext context) {
    final start = DateTime.fromMillisecondsSinceEpoch(session.startedAtMs);
    final mins = (session.durationSeconds / 60).floor();
    final label = mins >= 60
        ? '${mins ~/ 60}h ${mins % 60}m'
        : (mins > 0 ? '${mins}m' : '${session.durationSeconds}s');

    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: const Icon(Icons.shield_outlined, size: 18),
      title: Text('${DateFormat.MMMd().add_jm().format(start)} • ${session.networkType}'),
      trailing: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
