import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:safeshield/core/l10n/app_localizations.dart';
import 'package:safeshield/presentation/screens/activity_screen.dart';
import 'package:safeshield/presentation/screens/app_blocker_screen.dart';
import 'package:safeshield/presentation/screens/app_updates_screen.dart';
import 'package:safeshield/presentation/screens/blocked_site_screen.dart';
import 'package:safeshield/presentation/screens/custom_rules_screen.dart';
import 'package:safeshield/presentation/screens/dns_settings_screen.dart';
import 'package:safeshield/presentation/screens/filters_screen.dart';
import 'package:safeshield/presentation/screens/focus_screen.dart';
import 'package:safeshield/presentation/screens/home_dashboard_screen.dart';
import 'package:safeshield/presentation/screens/legal_info_screen.dart';
import 'package:safeshield/presentation/screens/onboarding_screen.dart';
import 'package:safeshield/presentation/screens/settings_screen.dart';
import 'package:safeshield/presentation/screens/splash_screen.dart';
import 'package:safeshield/presentation/screens/strict_mode_screen.dart';

GoRouter createSafeShieldRouter({
  GlobalKey<NavigatorState>? navigatorKey,
  String initialLocation = '/splash',
}) {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/blocked',
        builder: (_, state) => BlockedSiteScreen(
          domain: state.uri.queryParameters['domain'] ?? 'blocked.example',
          categoryId: state.uri.queryParameters['category'] ?? 'unknown',
        ),
      ),
      GoRoute(
        path: '/custom-rules',
        builder: (_, state) => CustomRulesScreen(
          initialTab: state.uri.queryParameters['tab'] ?? 'block',
        ),
      ),
      GoRoute(
        path: '/dns-settings',
        builder: (_, _) => const DnsSettingsScreen(),
      ),
      GoRoute(
        path: '/strict-mode',
        builder: (_, _) => const StrictModeScreen(),
      ),
      GoRoute(
        path: '/legal',
        builder: (_, state) => LegalInfoScreen(
          section: state.uri.queryParameters['section'] ?? 'privacy',
        ),
      ),
      GoRoute(
        path: '/app-updates',
        builder: (_, _) => const AppUpdatesScreen(),
      ),
      GoRoute(
        path: '/app-blocker',
        builder: (_, state) => AppBlockerScreen(
          initialFilter: state.uri.queryParameters['filter'] ?? 'all',
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _SafeShieldScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const HomeDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/filters',
                builder: (_, _) => const FiltersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/activity',
                builder: (_, _) => const ActivityScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/focus',
                builder: (_, _) => const FocusScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, _) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _SafeShieldScaffold extends StatelessWidget {
  const _SafeShieldScaffold({required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.shield_outlined),
              selectedIcon: const Icon(Icons.shield_rounded),
              label: l10n.navHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.tune_outlined),
              selectedIcon: const Icon(Icons.tune_rounded),
              label: l10n.navFilters,
            ),
            NavigationDestination(
              icon: const Icon(Icons.insights_outlined),
              selectedIcon: const Icon(Icons.insights_rounded),
              label: l10n.navActivity,
            ),
            NavigationDestination(
              icon: const Icon(Icons.timer_outlined),
              selectedIcon: const Icon(Icons.timer_rounded),
              label: l10n.navFocus,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: l10n.navSettings,
            ),
          ],
        ),
      ),
    );
  }
}
