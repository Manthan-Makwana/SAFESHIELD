import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeshield/domain/models/app_settings.dart';
import 'package:safeshield/domain/models/app_update_models.dart';
import 'package:safeshield/main.dart';
import 'package:safeshield/presentation/navigation/app_router.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'widget_test.dart';

void main() {
  testWidgets('inbuilt updater shows dashboard banner and triggers verified download', (tester) async {
    final db = InMemoryAppDatabase(
      initialSettings: const AppSettings(
        onboardingCompleted: true,
        updateManifestUrl: 'https://updates.example.com/version.json',
      ),
    );
    final bridge = FakeVpnBridge()
      ..nextUpdateResult = AppUpdateCheckResult(
        success: true,
        updateAvailable: true,
        currentVersionCode: 1,
        currentVersionName: '1.0.0',
        manifest: AppUpdateManifest(
          latestVersionCode: 2,
          latestVersionName: '1.1.0',
          apkUrl: 'https://updates.example.com/app-arm64-v8a-release.apk',
          sha256: 'a' * 64,
          selectedAbi: 'arm64-v8a',
          releaseNotes: 'Performance improvements and new filters.',
          mandatory: true,
        ),
      );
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
    await tester.pump(const Duration(milliseconds: 350));

    // Home Dashboard shows the update banner
    expect(find.text('SafeShield v1.1.0 Available'), findsOneWidget);
    await tester.tap(find.text('Update Now'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // AppUpdatesScreen renders update details and downloads on tap
    expect(find.text('Software Updates'), findsOneWidget);
    expect(find.textContaining('v1.1.0 (Build 2)'), findsOneWidget);
    expect(find.text('Performance improvements and new filters.'), findsOneWidget);

    await tester.tap(find.text('Download & Install Update'));
    await tester.pump();
    expect(bridge.downloadCalls, 1);

    bridge.dispose();
  });

  testWidgets('AppUpdatesScreen rejects non-HTTPS manifest URLs', (tester) async {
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

    router.push('/app-updates');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.enterText(
      find.byKey(const ValueKey('update_manifest_url_field')),
      'http://insecure.example.com/version.json',
    );
    await tester.tap(find.text('Check for Updates Now'));
    await tester.pump();

    expect(
      find.text('Update manifest URL must start with https://'),
      findsOneWidget,
    );

    bridge.dispose();
  });
}
