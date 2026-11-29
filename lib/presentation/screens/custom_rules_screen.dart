import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/domain/models/filter_category.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';
import 'package:safeshield/presentation/widgets/strict_mode_guard.dart';

class CustomRulesScreen extends ConsumerStatefulWidget {
  const CustomRulesScreen({super.key, this.initialTab = 'block'});
  final String initialTab;

  @override
  ConsumerState<CustomRulesScreen> createState() => _CustomRulesScreenState();
}

class _CustomRulesScreenState extends ConsumerState<CustomRulesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();
  String _search = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab == 'allow' ? 1 : 0,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  CustomRuleType get _activeType =>
      _tabController.index == 1 ? CustomRuleType.allow : CustomRuleType.block;

  Future<void> _showAddOrEditDialog({CustomRule? existing}) async {
    if (!await ensureStrictModeUnlocked(context, ref)) return;
    if (!mounted) return;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _RuleEditorDialog(
        existing: existing,
        initialType: existing?.type ?? _activeType,
      ),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Filtering rules updated.')),
      );
    }
  }

  Future<void> _showBulkPasteImportDialog() async {
    if (!await ensureStrictModeUnlocked(context, ref)) return;
    if (!mounted) return;

    final res = await showDialog<({int added, int skipped, int invalid})>(
      context: context,
      builder: (_) => _BulkImportDialog(initialType: _activeType),
    );

    if (res != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported ${res.added} rules (${res.skipped} duplicates, ${res.invalid} invalid skipped).',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Custom Website Rules'),
        bottom: TabBar(
          controller: _tabController,
          onTap: (_) => setState(() {}),
          tabs: [
            Tab(
              text:
                  'Blocklist (${state.customRules.where((r) => r.type == CustomRuleType.block).length})',
            ),
            Tab(
              text:
                  'Allowlist (${state.customRules.where((r) => r.type == CustomRuleType.allow).length})',
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'paste') {
                await _showBulkPasteImportDialog();
              } else if (v == 'import_file') {
                if (!await ensureStrictModeUnlocked(context, ref)) return;
                final res = await ref
                    .read(appControllerProvider.notifier)
                    .importRulesFromFile(_activeType);
                if (!mounted) return;
                if (!res.cancelled) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Imported ${res.added} rules (${res.skipped} duplicates, ${res.invalid} invalid).',
                      ),
                    ),
                  );
                }
              } else if (v == 'export_file') {
                final ok = await ref
                    .read(appControllerProvider.notifier)
                    .exportRulesToFile(_activeType);
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(ok ? 'Rules exported.' : 'Export cancelled.'),
                  ),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'paste', child: Text('Bulk Paste Domains')),
              PopupMenuItem(value: 'import_file', child: Text('Import from File')),
              PopupMenuItem(value: 'export_file', child: Text('Export to File')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddOrEditDialog(),
        icon: const Icon(Icons.add),
        label: Text(_activeType == CustomRuleType.allow ? 'Allow Domain' : 'Block Domain'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 18, color: cs.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Rule precedence: Custom Allowlist always overrides Custom Blocklist, Focus Mode, and Category filters.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Search custom domains...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _search = '');
                            },
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _RuleList(
                  rules: state.customRules
                      .where((r) =>
                          r.type == CustomRuleType.block &&
                          (_search.isEmpty || r.domain.contains(_search)))
                      .toList(),
                  emptyTitle: 'No custom blocked websites',
                  emptyBody: 'Add specific domains to block across all browsers and apps.',
                  onEdit: (r) => _showAddOrEditDialog(existing: r),
                  onDelete: (r) async {
                    if (!await ensureStrictModeUnlocked(context, ref)) return;
                    if (r.id != null) {
                      await ref.read(appControllerProvider.notifier).deleteCustomRule(r.id!);
                    }
                  },
                ),
                _RuleList(
                  rules: state.customRules
                      .where((r) =>
                          r.type == CustomRuleType.allow &&
                          (_search.isEmpty || r.domain.contains(_search)))
                      .toList(),
                  emptyTitle: 'No custom allowlisted websites',
                  emptyBody: 'Allowlisted domains bypass category and blocklist filtering.',
                  onEdit: (r) => _showAddOrEditDialog(existing: r),
                  onDelete: (r) async {
                    if (!await ensureStrictModeUnlocked(context, ref)) return;
                    if (r.id != null) {
                      await ref.read(appControllerProvider.notifier).deleteCustomRule(r.id!);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleEditorDialog extends ConsumerStatefulWidget {
  const _RuleEditorDialog({
    required this.existing,
    required this.initialType,
  });

  final CustomRule? existing;
  final CustomRuleType initialType;

  @override
  ConsumerState<_RuleEditorDialog> createState() => _RuleEditorDialogState();
}

class _RuleEditorDialogState extends ConsumerState<_RuleEditorDialog> {
  late final TextEditingController _domainCtrl;
  late final TextEditingController _noteCtrl;
  late CustomRuleType _type;
  late bool _includeSubdomains;
  int? _durationHours;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _domainCtrl = TextEditingController(text: widget.existing?.domain ?? '');
    _noteCtrl = TextEditingController(text: widget.existing?.note ?? '');
    _type = widget.initialType;
    _includeSubdomains = widget.existing?.includeSubdomains ?? true;
  }

  @override
  void dispose() {
    _domainCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add Domain Rule' : 'Edit Domain Rule'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedButton<CustomRuleType>(
              segments: const [
                ButtonSegment(value: CustomRuleType.block, label: Text('Block')),
                ButtonSegment(value: CustomRuleType.allow, label: Text('Allow')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('rule_domain_field'),
              controller: _domainCtrl,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'Domain or URL',
                hintText: 'example.com',
                errorText: _errorText,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('rule_note_field'),
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Optional note',
                hintText: 'Reason or reminder',
              ),
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Match subdomains'),
              subtitle: const Text('Applies to *.domain as well'),
              value: _includeSubdomains,
              onChanged: (v) => setState(() => _includeSubdomains = v),
            ),
            if (_type == CustomRuleType.block) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                initialValue: _durationHours,
                decoration: const InputDecoration(labelText: 'Duration'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Permanent')),
                  DropdownMenuItem(value: 1, child: Text('Temporary (1 hour)')),
                  DropdownMenuItem(value: 24, child: Text('Temporary (24 hours)')),
                  DropdownMenuItem(value: 168, child: Text('Temporary (7 days)')),
                ],
                onChanged: (v) => setState(() => _durationHours = v),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final expiresAt = (_type == CustomRuleType.block && _durationHours != null)
                ? DateTime.now()
                    .add(Duration(hours: _durationHours!))
                    .millisecondsSinceEpoch
                : null;
            final controller = ref.read(appControllerProvider.notifier);
            final res = widget.existing == null
                ? await controller.addCustomRule(
                    rawDomain: _domainCtrl.text,
                    type: _type,
                    includeSubdomains: _includeSubdomains,
                    note: _noteCtrl.text,
                    expiresAtMs: expiresAt,
                  )
                : await controller.editCustomRule(
                    widget.existing!,
                    rawDomain: _domainCtrl.text,
                    type: _type,
                    includeSubdomains: _includeSubdomains,
                    note: _noteCtrl.text,
                    expiresAtMs: expiresAt,
                  );
            if (!context.mounted) return;
            if (res.ok) {
              Navigator.of(context).pop(true);
            } else {
              setState(() => _errorText = res.message);
            }
          },
          child: Text(widget.existing == null ? 'Add Rule' : 'Save'),
        ),
      ],
    );
  }
}

class _BulkImportDialog extends ConsumerStatefulWidget {
  const _BulkImportDialog({required this.initialType});
  final CustomRuleType initialType;

  @override
  ConsumerState<_BulkImportDialog> createState() => _BulkImportDialogState();
}

class _BulkImportDialogState extends ConsumerState<_BulkImportDialog> {
  final TextEditingController _ctrl = TextEditingController();
  late CustomRuleType _targetType;

  @override
  void initState() {
    super.initState();
    _targetType = widget.initialType;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Bulk Import Domains'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<CustomRuleType>(
            segments: const [
              ButtonSegment(value: CustomRuleType.block, label: Text('Blocklist')),
              ButtonSegment(value: CustomRuleType.allow, label: Text('Allowlist')),
            ],
            selected: {_targetType},
            onSelectionChanged: (s) => setState(() => _targetType = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText:
                  'One domain per line (or hosts format):\nexample.com\n0.0.0.0 tracker.example.net',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final res = await ref
                .read(appControllerProvider.notifier)
                .bulkImportRules(_ctrl.text, _targetType);
            if (context.mounted) Navigator.of(context).pop(res);
          },
          child: const Text('Import'),
        ),
      ],
    );
  }
}

class _RuleList extends StatelessWidget {
  const _RuleList({
    required this.rules,
    required this.emptyTitle,
    required this.emptyBody,
    required this.onEdit,
    required this.onDelete,
  });

  final List<CustomRule> rules;
  final String emptyTitle;
  final String emptyBody;
  final ValueChanged<CustomRule> onEdit;
  final ValueChanged<CustomRule> onDelete;

  @override
  Widget build(BuildContext context) {
    if (rules.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.rule_folder_outlined,
                size: 46,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(emptyTitle, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                emptyBody,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
      itemCount: rules.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final rule = rules[index];
        final isAllow = rule.type == CustomRuleType.allow;
        final expiryLabel = rule.expiresAtMs != null
            ? (rule.isExpired
                ? 'Expired'
                : 'Until ${DateFormat.MMMd().add_jm().format(DateTime.fromMillisecondsSinceEpoch(rule.expiresAtMs!))}')
            : null;

        return SectionCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                isAllow ? Icons.check_circle_outline : Icons.block_outlined,
                color: isAllow ? AppColors.emeraldGreen : AppColors.warningRed,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rule.domain, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (rule.includeSubdomains) 'Includes subdomains' else 'Exact domain',
                        ?expiryLabel,
                        ?rule.note,
                      ].join(' • '),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit rule',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () => onEdit(rule),
              ),
              IconButton(
                tooltip: 'Delete rule',
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => onDelete(rule),
              ),
            ],
          ),
        );
      },
    );
  }
}
