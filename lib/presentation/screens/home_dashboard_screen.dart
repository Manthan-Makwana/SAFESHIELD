import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/core/constants/dns_providers.dart';
import 'package:safeshield/core/constants/legal_config.dart';
import 'package:safeshield/core/l10n/app_localizations.dart';
import 'package:safeshield/domain/models/vpn_status.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/safeshield_logo.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';

class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  ConsumerState<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  Timer? _durationTimer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateElapsed();
    });
  }

  void _updateElapsed() {
    final status = ref.read(appControllerProvider).vpnStatus;
    final start = status.sessionStartedAtMs;
    if (!status.state.isActive || start == null) {
      if (_elapsed != Duration.zero && mounted) {
        setState(() => _elapsed = Duration.zero);
      }
      return;
    }
    final next = Duration(
      milliseconds: (DateTime.now().millisecondsSinceEpoch - start).clamp(0, 864000000),
    );
    if (mounted) setState(() => _elapsed = next);
  }

  Future<void> _handleProtectionToggle() async {
    HapticFeedback.mediumImpact();
    final state = ref.read(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);

    if (!state.vpnStatus.state.isActive && !state.hasAcceptedVpnDisclosure) {
      final dnsName = DnsProviders.byId(state.settings.dnsProviderId).name;
      final agreed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.vpn_lock_outlined, color: AppColors.electricBlue),
              SizedBox(width: 10),
              Expanded(child: Text('VPN Usage Disclosure')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SafeShield uses Android\'s VpnService API solely to filter DNS domain lookups locally on your device:',
                ),
                const SizedBox(height: 10),
                const Text(
                  '• Only DNS queries enter the local TUN interface (no emails, messages, passwords, or HTTPS contents are routed or inspected).\n'
                  '• SafeShield does NOT use remote VPN servers and does NOT hide your IP address.\n'
                  '• Detailed blocked-domain logs are OFF by default.',
                ),
                const SizedBox(height: 10),
                Text(
                  '• Allowed DNS domain lookups are forwarded to your selected DNS provider ($dnsName).',
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () {
                    Navigator.of(ctx).pop(false);
                    context.push('/legal?section=vpn');
                  },
                  child: const Text('Read Full VPN Usage Disclosure'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('vpn_disclosure_accept_button'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('I Understand & Continue'),
            ),
          ],
        ),
      );
      if (agreed != true) return;
      await controller.recordVpnDisclosureConsent();
    }

    await controller.toggleProtection();
  }

  Future<void> _showPolicyUpdateDialog() async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Updated Legal Policies'),
        content: const Text(
          'SafeShield\'s Privacy Policy (v${LegalConfig.privacyPolicyVersion}) and Terms & Conditions (v${LegalConfig.termsVersion}) have been updated with detailed data-handling and DPDP/GDPR disclosures.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop(false);
              context.push('/legal?section=privacy');
            },
            child: const Text('Read Policies'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Acknowledge'),
          ),
        ],
      ),
    );
    if (accepted == true) {
      await ref.read(appControllerProvider.notifier).recordMandatoryPolicyConsent();
    }
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = two(d.inHours);
    final m = two(d.inMinutes.remainder(60));
    final s = two(d.inSeconds.remainder(60));
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final vpn = state.vpnStatus;
    final reduceMotion = state.settings.reducedMotion ||
        MediaQuery.maybeOf(context)?.disableAnimations == true;
    if (reduceMotion && _pulseController.isAnimating) {
      _pulseController.stop();
    } else if (!reduceMotion && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }

    final startMs = vpn.sessionStartedAtMs;
    final liveDuration = (vpn.state.isActive && startMs != null)
        ? Duration(
            milliseconds:
                (DateTime.now().millisecondsSinceEpoch - startMs).clamp(0, 864000000),
          )
        : Duration.zero;

    final lastUpdateText = state.blocklistMeta.lastUpdatedMs > 0
        ? DateFormat.MMMd().add_jm().format(
              DateTime.fromMillisecondsSinceEpoch(state.blocklistMeta.lastUpdatedMs),
            )
        : 'Built-in baseline';

    final dnsProvider = DnsProviders.byId(state.settings.dnsProviderId);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            SafeShieldLogo(size: 30, isProtected: vpn.state.isActive),
            const SizedBox(width: 10),
            Text(l10n.appName),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.navSettings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.go('/settings'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(appControllerProvider.notifier).refreshAnalytics(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            if (state.needsPolicyUpdateAck) ...[
              _WarningBanner(
                icon: Icons.policy_outlined,
                color: AppColors.electricBlue,
                title: 'Updated Legal & Privacy Disclosures',
                message:
                    'Privacy Policy v${LegalConfig.privacyPolicyVersion} & Terms v${LegalConfig.termsVersion} are available for review.',
                actionLabel: 'Review & Acknowledge',
                onAction: _showPolicyUpdateDialog,
              ),
              const SizedBox(height: 12),
            ],
            if (state.availableUpdate?.updateAvailable == true &&
                state.availableUpdate?.manifest != null) ...[
              _WarningBanner(
                icon: Icons.system_update_outlined,
                color: AppColors.electricBlue,
                title:
                    'SafeShield v${state.availableUpdate!.manifest!.latestVersionName} Available',
                message: state.availableUpdate!.manifest!.releaseNotes.isNotEmpty
                    ? state.availableUpdate!.manifest!.releaseNotes
                    : 'A newer version of SafeShield is ready to install.',
                actionLabel: 'Update Now',
                onAction: () => context.push('/app-updates'),
              ),
              const SizedBox(height: 12),
            ],
            if (vpn.privateDnsActive) ...[
              _WarningBanner(
                icon: Icons.dns_outlined,
                color: AppColors.amberCaution,
                title: 'Android Private DNS Detected',
                message:
                    'Your device is using Private DNS${vpn.privateDnsHost != null ? " (${vpn.privateDnsHost})" : ""}. '
                    'Encrypted DoT bypasses local VPN port-53 filtering unless set to Off or Automatic.',
                actionLabel: 'Network Settings',
                onAction: () => ref.read(vpnBridgeProvider).openPrivateDnsSettings(),
              ),
              const SizedBox(height: 12),
            ],
            if (vpn.state == VpnProtectionState.error ||
                vpn.state == VpnProtectionState.permissionRequired) ...[
              _WarningBanner(
                icon: Icons.error_outline,
                color: AppColors.warningRed,
                title: vpn.state == VpnProtectionState.permissionRequired
                    ? 'VPN Permission Needed'
                    : 'Protection Needs Attention',
                message: vpn.errorMessage ??
                    'SafeShield needs Android VPN permission to establish local filtering.',
                actionLabel: 'Retry',
                onAction: _handleProtectionToggle,
              ),
              const SizedBox(height: 12),
            ],
            SectionCard(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: Column(
                children: [
                  _ProtectionStatusPill(status: vpn.state, l10n: l10n),
                  const SizedBox(height: 22),
                  _ProtectionToggleButton(
                    status: vpn.state,
                    pulseController: _pulseController,
                    reduceMotion: reduceMotion,
                    onTap: _handleProtectionToggle,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    vpn.state.isActive ? l10n.tapToDisconnect : l10n.tapToProtect,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroMetric(
                          label: 'Session',
                          value: _formatDuration(
                            _elapsed > liveDuration ? _elapsed : liveDuration,
                          ),
                          icon: Icons.timer_outlined,
                        ),
                      ),
                      Container(width: 1, height: 34, color: cs.outline),
                      Expanded(
                        child: _HeroMetric(
                          label: 'Network',
                          value: vpn.networkType,
                          icon: vpn.networkType == 'Wi-Fi'
                              ? Icons.wifi_rounded
                              : vpn.networkType == 'Offline'
                                  ? Icons.wifi_off_rounded
                                  : Icons.cell_tower_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SectionCard(
                    onTap: () => context.go('/activity'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Icon(Icons.gpp_good_outlined, color: AppColors.emeraldGreen),
                            Icon(Icons.chevron_right, size: 18, color: cs.onSurfaceVariant),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${vpn.todayBlockedCount}',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Blocked today',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SectionCard(
                    onTap: () => context.go('/filters'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Icon(Icons.tune_rounded, color: cs.primary),
                            Icon(Icons.chevron_right, size: 18, color: cs.onSurfaceVariant),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${state.activeCategoryCount}/${state.categories.length}',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Active categories',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SectionCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.cloud_download_outlined, color: cs.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Blocklist Database',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '$lastUpdateText • ${state.blocklistMeta.totalDomains} domains',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      if (state.isUpdatingBlocklists)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        TextButton(
                          onPressed: () async {
                            final res = await ref
                                .read(appControllerProvider.notifier)
                                .updateBlocklistsNow();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(res.message)),
                              );
                            }
                          },
                          child: const Text('Update'),
                        ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(),
                  ),
                  InkWell(
                    onTap: () => context.push('/dns-settings'),
                    borderRadius: BorderRadius.circular(10),
                    child: Row(
                      children: [
                        Icon(Icons.public_outlined, color: cs.onSurfaceVariant),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Upstream DNS',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${dnsProvider.name}${state.settings.useDoh && dnsProvider.supportsDoh ? " (DoH)" : ""}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quick Protection Controls',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: Icon(
                          state.settings.safeSearchEnabled
                              ? Icons.check_circle
                              : Icons.search,
                          size: 16,
                          color: state.settings.safeSearchEnabled
                              ? AppColors.emeraldGreen
                              : cs.onSurfaceVariant,
                        ),
                        label: Text(
                          state.settings.safeSearchEnabled
                              ? 'SafeSearch On'
                              : 'SafeSearch Off',
                        ),
                        onPressed: () {
                          ref.read(appControllerProvider.notifier).updateSettings(
                                state.settings.copyWith(
                                  safeSearchEnabled: !state.settings.safeSearchEnabled,
                                ),
                              );
                        },
                      ),
                      ActionChip(
                        avatar: Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: state.focusSession.isActive
                              ? AppColors.emeraldGreen
                              : cs.onSurfaceVariant,
                        ),
                        label: Text(
                          state.focusSession.isActive
                              ? '${state.focusSession.preset.title} Active'
                              : 'Focus Mode',
                        ),
                        onPressed: () => context.go('/focus'),
                      ),
                      ActionChip(
                        avatar: Icon(
                          Icons.lock_outline,
                          size: 16,
                          color: state.settings.strictModeEnabled
                              ? AppColors.electricBlue
                              : cs.onSurfaceVariant,
                        ),
                        label: Text(
                          state.settings.strictModeEnabled
                              ? 'Strict Mode On'
                              : 'Strict Mode',
                        ),
                        onPressed: () => context.push('/strict-mode'),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.rule_outlined, size: 16),
                        label: Text('Custom Rules (${state.customRules.length})'),
                        onPressed: () => context.push('/custom-rules'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProtectionStatusPill extends StatelessWidget {
  const _ProtectionStatusPill({required this.status, required this.l10n});
  final VpnProtectionState status;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (status) {
      VpnProtectionState.protected => (
          l10n.statusProtected,
          AppColors.emeraldGreen,
          Icons.verified_user_rounded,
        ),
      VpnProtectionState.connecting => (
          l10n.statusConnecting,
          AppColors.electricBlue,
          Icons.sync_rounded,
        ),
      VpnProtectionState.reconnecting => (
          l10n.statusReconnecting,
          AppColors.amberCaution,
          Icons.sync_problem_rounded,
        ),
      VpnProtectionState.disconnecting => (
          l10n.statusDisconnecting,
          AppColors.slateGrey,
          Icons.power_settings_new_rounded,
        ),
      VpnProtectionState.permissionRequired => (
          l10n.statusPermissionRequired,
          AppColors.amberCaution,
          Icons.vpn_key_outlined,
        ),
      VpnProtectionState.error => (
          l10n.statusError,
          AppColors.warningRed,
          Icons.error_outline_rounded,
        ),
      VpnProtectionState.disconnected => (
          l10n.statusDisconnected,
          AppColors.slateGrey,
          Icons.shield_outlined,
        ),
    };
    return StatusPill(label: label, color: color, icon: icon);
  }
}

class _ProtectionToggleButton extends StatelessWidget {
  const _ProtectionToggleButton({
    required this.status,
    required this.pulseController,
    required this.reduceMotion,
    required this.onTap,
  });

  final VpnProtectionState status;
  final AnimationController pulseController;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isActive = status == VpnProtectionState.protected;
    final isBusy = status.isTransitioning || status == VpnProtectionState.reconnecting;
    final isError = status == VpnProtectionState.error ||
        status == VpnProtectionState.permissionRequired;

    final ringColor = isActive
        ? AppColors.emeraldGreen
        : isError
            ? AppColors.warningRed
            : isBusy
                ? AppColors.electricBlue
                : AppColors.slateGrey;

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: isActive ? 'Disable SafeShield protection' : 'Enable SafeShield protection',
      child: AnimatedBuilder(
        key: const ValueKey('protection_toggle_button'),
        animation: pulseController,
        builder: (context, child) {
          final pulse = (isActive && !reduceMotion) ? pulseController.value : 0.0;
          return Container(
            width: 172,
            height: 172,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ringColor.withValues(alpha: 0.08 + pulse * 0.07),
              border: Border.all(
                color: ringColor.withValues(alpha: 0.30 + pulse * 0.25),
                width: 2.5,
              ),
            ),
            padding: const EdgeInsets.all(14),
            child: child,
          );
        },
        child: Material(
          color: isActive
              ? AppColors.emeraldGreen
              : isError
                  ? AppColors.warningRed
                  : Theme.of(context).colorScheme.surfaceContainer,
          shape: const CircleBorder(),
          elevation: isActive ? 4 : 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: status.isTransitioning ? null : onTap,
            child: Center(
              child: isBusy
                  ? SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: isActive ? AppColors.pureWhite : AppColors.electricBlue,
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isActive
                              ? Icons.shield_rounded
                              : isError
                                  ? Icons.gpp_bad_outlined
                                  : Icons.power_settings_new_rounded,
                          size: 46,
                          color: (isActive || isError)
                              ? AppColors.pureWhite
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isActive ? 'ON' : 'OFF',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: (isActive || isError)
                                ? AppColors.pureWhite
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: cs.onSurfaceVariant),
            const SizedBox(width: 5),
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
      ],
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.w700, color: color),
                ),
                const SizedBox(height: 3),
                Text(message, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onAction,
                  child: Text(actionLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
