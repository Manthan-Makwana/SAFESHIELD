import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeshield/domain/models/app_block_rule.dart';
import 'package:safeshield/domain/models/app_settings.dart';
import 'package:safeshield/domain/models/focus_models.dart';
import 'package:safeshield/main.dart';
import 'package:safeshield/presentation/navigation/app_router.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'widget_test.dart';

void main() {
  testWidgets('AppBlockerScreen toggles YouTube for both Screen Lock and DNS Shield', (tester) async {
    final db = InMemoryAppDatabase(
      initialSettings: const AppSettings(onboardingCompleted: true),
    );
    final bridge = FakeVpnBridge();
    final router = createSafeShieldRouter(initialLocation: '/splash');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          vpnBridgeProvider.overrideWithValue(bridge),
        ],
        child: SafeShieldApp(router: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    router.push('/app-blocker');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Dual App Protection (DNS + Screen Lock)'), findsOneWidget);
    expect(find.text('1. Usage Access (detect opened app)'), findsOneWidget);

    final youtubeChip = find.byKey(const ValueKey('preset_chip_com.google.android.youtube'));
    expect(youtubeChip, findsOneWidget);
    await tester.tap(youtubeChip);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Option 1 DNS domains merged into blockRules
    final blockRules = bridge.lastReloadedConfig?['blockRules'] as List?;
    expect(blockRules, isNotNull);
    final blockedDomains = blockRules!.map((e) => (e as Map)['domain']).toSet();
    expect(blockedDomains, containsAll(['youtube.com', 'googlevideo.com']));

    // Option 2 package launch rule synced to native AppBlockerEngine
    final appRules = bridge.lastReloadedConfig?['appBlockRules'] as List?;
    expect(appRules, isNotNull);
    expect(appRules!.first['packageName'], 'com.google.android.youtube');
    expect(appRules.first['blockLaunch'], isTrue);
    expect(appRules.first['blockNetwork'], isTrue);

    bridge.dispose();
  });

  testWidgets('Focus-only app rule routes domains into focusDomains cleanly', (tester) async {
    final db = InMemoryAppDatabase(
      initialSettings: const AppSettings(onboardingCompleted: true),
    );
    await db.upsertAppBlockRule(
      const AppBlockRule(
        packageName: 'com.instagram.android',
        appName: 'Instagram',
        scope: AppBlockScope.focusOnly,
        blockLaunch: true,
        blockNetwork: true,
        domains: ['instagram.com', 'cdninstagram.com'],
        enabled: true,
        createdAtMs: 1700000000000,
      ),
    );

    final bridge = FakeVpnBridge();
    final router = createSafeShieldRouter(initialLocation: '/splash');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          vpnBridgeProvider.overrideWithValue(bridge),
        ],
        child: SafeShieldApp(router: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Verify Focus-only domains go into focusDomains, NOT permanent blockRules
    final blockRules = (bridge.lastReloadedConfig?['blockRules'] as List?) ?? const [];
    expect(blockRules.any((e) => (e as Map)['domain'] == 'instagram.com'), isFalse);

    final focusDomains = (bridge.lastReloadedConfig?['focusDomains'] as List?) ?? const [];
    expect(focusDomains, containsAll(['instagram.com', 'cdninstagram.com']));
    expect(bridge.lastReloadedConfig?['focusActive'], isFalse);

    // Start Study Focus Session -> focusActive becomes true
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SafeShieldApp)),
    );
    await container.read(appControllerProvider.notifier).startFocusSession(
          preset: FocusModePreset.study,
          durationMinutes: 30,
          categories: {'social_media'},
          customDomains: const [],
        );
    expect(bridge.lastReloadedConfig?['focusActive'], isTrue);

    bridge.dispose();
  });
}
