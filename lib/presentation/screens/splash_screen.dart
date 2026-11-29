import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/safeshield_logo.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  Future<void> _boot() async {
    await ref.read(appControllerProvider.notifier).initialize();
    if (!mounted || _navigated) return;
    _navigated = true;

    final state = ref.read(appControllerProvider);
    if (state.pendingBlockedDomain != null) {
      context.go(
        '/blocked?domain=${Uri.encodeComponent(state.pendingBlockedDomain!)}'
        '&category=${Uri.encodeComponent(state.pendingBlockedCategoryId ?? "unknown")}',
      );
      return;
    }

    if (state.settings.onboardingCompleted) {
      context.go('/home');
      if (state.pendingOpenRoute != null) {
        final route = state.pendingOpenRoute!;
        ref.read(appControllerProvider.notifier).clearPendingOpenRoute();
        context.push(route);
      }
    } else {
      context.go('/onboarding');
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final cs = Theme.of(context).colorScheme;
    final reduceMotion = state.settings.reducedMotion ||
        MediaQuery.maybeOf(context)?.disableAnimations == true;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    final scale = reduceMotion ? 1.0 : 1.0 + (_pulseController.value * 0.04);
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cs.primary.withValues(alpha: 0.10),
                    ),
                    child: const Center(
                      child: SafeShieldLogo(size: 64, isProtected: true),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'SafeShield',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'A safer internet starts here.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.electricBlue,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        state.initStatusText,
                        style: Theme.of(context).textTheme.bodyMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
