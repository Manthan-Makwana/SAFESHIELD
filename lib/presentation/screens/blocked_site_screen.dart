import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/core/constants/category_catalog.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/safeshield_logo.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';

class BlockedSiteScreen extends ConsumerWidget {
  const BlockedSiteScreen({
    super.key,
    required this.domain,
    required this.categoryId,
  });

  final String domain;
  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final categoryName = CategoryCatalog.displayNameFor(categoryId);
    final categoryDef = CategoryCatalog.byId(categoryId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('SafeShield Protection'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            ref.read(appControllerProvider.notifier).clearPendingBlockedSite();
            context.go('/home');
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.warningRed.withValues(alpha: 0.12),
                  ),
                  child: const Center(
                    child: SafeShieldLogo(size: 48, isProtected: true),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Website Blocked by SafeShield',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Center(
                child: StatusPill(
                  label: categoryName,
                  color: AppColors.warningRed,
                  icon: categoryDef?.icon ?? Icons.shield_outlined,
                ),
              ),
              const SizedBox(height: 20),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Domain', style: Theme.of(context).textTheme.labelMedium),
                    const SizedBox(height: 4),
                    SelectableText(
                      domain,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    Text('Reason', style: Theme.of(context).textTheme.labelMedium),
                    const SizedBox(height: 4),
                    Text(
                      categoryDef?.description ??
                          'This domain matched your active SafeShield filtering rules and was safely blocked at DNS resolution without intercepting HTTPS traffic.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () {
                  ref.read(appControllerProvider.notifier).clearPendingBlockedSite();
                  context.go('/home');
                },
                icon: const Icon(Icons.shield_outlined),
                label: const Text('Return to Safety'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _showFalsePositiveDialog(context, categoryName),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Report False Positive'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showFalsePositiveDialog(
    BuildContext context,
    String categoryName,
  ) async {
    final allowNow = await showDialog<bool>(
      context: context,
      builder: (_) => _FalsePositiveDialog(
        domain: domain,
        categoryId: categoryId,
        categoryName: categoryName,
      ),
    );

    if (allowNow != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            allowNow
                ? 'Saved report and added $domain to your Custom Allowlist.'
                : 'False-positive report saved locally for review.',
          ),
        ),
      );
    }
  }
}

class _FalsePositiveDialog extends ConsumerStatefulWidget {
  const _FalsePositiveDialog({
    required this.domain,
    required this.categoryId,
    required this.categoryName,
  });

  final String domain;
  final String categoryId;
  final String categoryName;

  @override
  ConsumerState<_FalsePositiveDialog> createState() => _FalsePositiveDialogState();
}

class _FalsePositiveDialogState extends ConsumerState<_FalsePositiveDialog> {
  final TextEditingController _commentCtrl = TextEditingController();
  bool _allowNow = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Report False Positive'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Domain: ${widget.domain}\nCategory: ${widget.categoryName}'),
          const SizedBox(height: 12),
          TextField(
            controller: _commentCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Optional note',
              hintText: 'Why should this website be allowed?',
            ),
          ),
          const SizedBox(height: 10),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _allowNow,
            onChanged: (v) => setState(() => _allowNow = v ?? false),
            title: const Text('Add to Custom Allowlist now'),
            subtitle: const Text('Overrides this category block on this device.'),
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
            await ref.read(appControllerProvider.notifier).submitFalsePositiveReport(
                  domain: widget.domain,
                  categoryId: widget.categoryId,
                  comment: _commentCtrl.text,
                  allowDomainNow: _allowNow,
                );
            if (context.mounted) Navigator.of(context).pop(_allowNow);
          },
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
