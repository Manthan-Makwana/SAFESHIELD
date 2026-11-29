import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/core/constants/legal_config.dart';
import 'package:safeshield/core/constants/legal_texts.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/safeshield_logo.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;
  bool _acceptedPolicies = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool fromConsentScreen}) async {
    if (fromConsentScreen && !_acceptedPolicies) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please acknowledge the Privacy Policy and Terms & Conditions to continue.',
          ),
        ),
      );
      return;
    }
    await ref
        .read(appControllerProvider.notifier)
        .completeOnboarding(recordPolicyConsent: _acceptedPolicies);
    if (mounted) context.go('/home');
  }

  void _showLegalModal(String title, String body) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(ctx).textTheme.headlineMedium),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Text(body, style: Theme.of(ctx).textTheme.bodyLarge),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reduceMotion = ref.watch(appControllerProvider).settings.reducedMotion;

    final pages = [
      _OnboardingPageData(
        title: 'Protect your digital life',
        description:
            'SafeShield creates an on-device Android VPN filter to block harmful, adult, phishing, gambling, and malicious websites across browsers and apps.',
        bulletPoints: const [
          'Works across Chrome, Incognito, Firefox, Edge & in-app links',
          'Supports Wi-Fi and 4G/5G mobile data over IPv4 & IPv6',
          'Zero root access or paid remote VPN server required',
        ],
        accent: AppColors.electricBlue,
        icon: Icons.verified_user_outlined,
        isBrandHero: true,
      ),
      _OnboardingPageData(
        title: 'Take control of your internet',
        description:
            'Enable or disable 15 independent filtering categories, add custom allowlist or blocklist domains, and activate Focus Mode when you need distraction-free hours.',
        bulletPoints: const [
          'Curated default protection enabled out of the box',
          'Optional social, gaming, ads, trackers & Focus schedules',
          'Custom allowlist always overrides category blocks',
        ],
        accent: AppColors.emeraldGreen,
        icon: Icons.tune_rounded,
      ),
      _OnboardingPageData(
        title: 'Privacy comes first',
        description:
            'All filtering happens locally on your Android device. SafeShield never installs root certificates, never decrypts HTTPS pages, and disables detailed history logs by default.',
        bulletPoints: const [
          'Local Android VpnService inspects DNS domain lookups only',
          'Selected upstream DNS providers receive allowed domain queries',
          'Clear local history or export your rules at any time',
        ],
        accent: AppColors.electricBlueBright,
        icon: Icons.privacy_tip_outlined,
        showPrivacyActions: true,
      ),
    ];

    final current = pages[_pageIndex];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const SafeShieldLogo(size: 28, isProtected: true),
                      const SizedBox(width: 8),
                      Text('SafeShield', style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                  if (_pageIndex < pages.length - 1)
                    TextButton(
                      onPressed: () => _finish(fromConsentScreen: false),
                      child: const Text('Skip'),
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: pages.length,
                onPageChanged: (index) => setState(() => _pageIndex = index),
                itemBuilder: (context, index) {
                  final item = pages[index];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            color: item.accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: item.accent.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Center(
                            child: item.isBrandHero
                                ? const SafeShieldLogo(size: 50, isProtected: true)
                                : Icon(item.icon, size: 40, color: item.accent),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          item.title,
                          style: Theme.of(context).textTheme.headlineLarge,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.description,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 24),
                        ...item.bulletPoints.map(
                          (point) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 20,
                                  color: AppColors.emeraldGreen,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    point,
                                    style: Theme.of(context).textTheme.bodyLarge,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (item.showPrivacyActions) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _showLegalModal(
                                  'VPN Permission Usage',
                                  LegalTexts.vpnDisclosure,
                                ),
                                icon: const Icon(Icons.vpn_lock_outlined, size: 18),
                                label: const Text('How VPN Works'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _showLegalModal(
                                  'Privacy Policy',
                                  LegalTexts.privacyPolicy,
                                ),
                                icon: const Icon(Icons.description_outlined, size: 18),
                                label: const Text('Privacy Policy'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _showLegalModal(
                                  'Terms & Conditions',
                                  LegalTexts.termsAndConditions,
                                ),
                                icon: const Icon(Icons.gavel_outlined, size: 18),
                                label: const Text('Terms'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          CheckboxListTile(
                            key: const ValueKey('onboarding_policy_checkbox'),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: _acceptedPolicies,
                            onChanged: (v) =>
                                setState(() => _acceptedPolicies = v ?? false),
                            title: const Text(
                              'I agree to the Terms & Conditions (v${LegalConfig.termsVersion}) and acknowledge the Privacy Policy (v${LegalConfig.privacyPolicyVersion}).',
                              style: TextStyle(fontSize: 13.5),
                            ),
                            subtitle: const Text(
                              'Detailed domain logging remains OFF by default unless you enable it later.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(pages.length, (i) {
                      final active = i == _pageIndex;
                      return AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? current.accent
                              : cs.onSurfaceVariant.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (_pageIndex < pages.length - 1) {
                          _pageController.nextPage(
                            duration: reduceMotion
                                ? const Duration(milliseconds: 1)
                                : const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                          );
                        } else {
                          _finish(fromConsentScreen: true);
                        }
                      },
                      child: Text(
                        _pageIndex < pages.length - 1 ? 'Continue' : 'Get Started',
                      ),
                    ),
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

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.title,
    required this.description,
    required this.bulletPoints,
    required this.accent,
    required this.icon,
    this.isBrandHero = false,
    this.showPrivacyActions = false,
  });

  final String title;
  final String description;
  final List<String> bulletPoints;
  final Color accent;
  final IconData icon;
  final bool isBrandHero;
  final bool showPrivacyActions;
}
