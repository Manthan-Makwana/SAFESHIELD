import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeshield/core/constants/category_catalog.dart';
import 'package:safeshield/data/database/app_database.dart';
import 'package:safeshield/data/native/vpn_bridge.dart';
import 'package:safeshield/domain/models/app_block_rule.dart';
import 'package:safeshield/domain/models/app_settings.dart';
import 'package:safeshield/domain/models/app_update_models.dart';
import 'package:safeshield/domain/models/filter_category.dart';
import 'package:safeshield/domain/models/focus_models.dart';
import 'package:safeshield/domain/models/vpn_status.dart';
import 'package:safeshield/main.dart';
import 'package:safeshield/presentation/navigation/app_router.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';

class InMemoryAppDatabase implements AppDatabase {
  InMemoryAppDatabase({AppSettings? initialSettings})
      : _settings = initialSettings ?? const AppSettings();

  AppSettings _settings;
  final Map<String, bool> _categories = {
    for (final c in CategoryCatalog.all) c.id: c.defaultEnabled,
  };
  final List<CustomRule> _rules = [];
  final List<AppBlockRule> _appBlockRules = [];
  int _nextRuleId = 1;
  ActiveFocusSession _focusSession = const ActiveFocusSession();
  final List<FocusSchedule> _schedules = [];
  int _nextScheduleId = 1;

  @override
  Future<void> close() async {}

  @override
  Future<AppSettings> loadSettings() async => _settings;

  @override
  Future<void> saveSettings(AppSettings s) async => _settings = s;

  @override
  Future<void> resetSettingsToRecommended() async {
    _settings = const AppSettings(onboardingCompleted: true);
    await resetCategoriesToRecommended();
  }

  @override
  Future<Map<String, bool>> loadCategoryStates() async => Map.of(_categories);

  @override
  Future<void> setCategoryEnabled(String categoryId, bool enabled) async {
    _categories[categoryId] = enabled;
  }

  @override
  Future<void> resetCategoriesToRecommended() async {
    for (final c in CategoryCatalog.all) {
      _categories[c.id] = c.defaultEnabled;
    }
  }

  @override
  Future<List<CustomRule>> loadCustomRules() async => List.of(_rules);

  @override
  Future<int> upsertCustomRule(CustomRule rule) async {
    final id = rule.id ?? _nextRuleId++;
    _rules.removeWhere((r) => r.domain == rule.domain && r.type == rule.type);
    _rules.insert(0, rule.copyWith(id: id));
    return id;
  }

  @override
  Future<void> updateCustomRule(CustomRule rule) async {
    final idx = _rules.indexWhere((r) => r.id == rule.id);
    if (idx >= 0) _rules[idx] = rule;
  }

  @override
  Future<void> deleteCustomRule(int id) async {
    _rules.removeWhere((r) => r.id == id);
  }

  @override
  Future<ActiveFocusSession> loadFocusSession() async => _focusSession;

  @override
  Future<void> saveFocusSession(ActiveFocusSession session) async {
    _focusSession = session;
  }

  @override
  Future<List<FocusSchedule>> loadFocusSchedules() async => List.of(_schedules);

  @override
  Future<int> saveFocusSchedule(FocusSchedule schedule) async {
    if (schedule.id != null) {
      final idx = _schedules.indexWhere((s) => s.id == schedule.id);
      if (idx >= 0) _schedules[idx] = schedule;
      return schedule.id!;
    }
    final id = _nextScheduleId++;
    _schedules.add(schedule.copyWith(id: id));
    return id;
  }

  @override
  Future<void> deleteFocusSchedule(int id) async {
    _schedules.removeWhere((s) => s.id == id);
  }

  @override
  Future<void> saveFalsePositiveReport({
    required String domain,
    required String categoryId,
    String? comment,
  }) async {}

  @override
  Future<List<AppBlockRule>> loadAppBlockRules() async => List.of(_appBlockRules);

  @override
  Future<void> upsertAppBlockRule(AppBlockRule rule) async {
    _appBlockRules.removeWhere((r) => r.packageName == rule.packageName);
    _appBlockRules.insert(0, rule);
  }

  @override
  Future<void> deleteAppBlockRule(String packageName) async {
    _appBlockRules.removeWhere((r) => r.packageName == packageName);
  }
}

class FakeVpnBridge implements VpnBridge {
  final StreamController<Map<Object?, Object?>> _events =
      StreamController<Map<Object?, Object?>>.broadcast();

  VpnStatus currentStatus = const VpnStatus(
    state: VpnProtectionState.disconnected,
    networkType: 'Wi-Fi',
    todayBlockedCount: 0,
  );
  AnalyticsSnapshot analytics = const AnalyticsSnapshot();
  Map<String, Object?>? lastReloadedConfig;
  int startCalls = 0;
  int stopCalls = 0;

  @override
  Stream<Map<Object?, Object?>> get nativeEvents => _events.stream;

  void emitStatus(VpnStatus status) {
    currentStatus = status;
    _events.add(status.toMap());
  }

  @override
  Future<VpnStatus> getVpnState() async => currentStatus;

  @override
  Future<bool> prepareAndStartVpn() async {
    startCalls++;
    emitStatus(
      currentStatus.copyWith(
        state: VpnProtectionState.connecting,
        clearError: true,
      ),
    );
    emitStatus(
      currentStatus.copyWith(
        state: VpnProtectionState.protected,
        sessionStartedAtMs: DateTime.now().millisecondsSinceEpoch,
        clearError: true,
      ),
    );
    return true;
  }

  @override
  Future<bool> stopVpn() async {
    stopCalls++;
    emitStatus(
      currentStatus.copyWith(
        state: VpnProtectionState.disconnected,
        clearSessionStart: true,
      ),
    );
    return true;
  }

  @override
  Future<bool> reloadRules(Map<String, Object?> config) async {
    lastReloadedConfig = config;
    return true;
  }

  @override
  Future<BlocklistUpdateResponse> updateBlocklistsNow({List<String>? sourceIds}) async =>
      const BlocklistUpdateResponse(
        success: true,
        totalDomains: 120000,
        updatedSources: 5,
        failedSources: [],
        message: 'Updated 5 sources (120000 unique domains).',
      );

  @override
  Future<BlocklistMetaSummary> getBlocklistMeta() async =>
      const BlocklistMetaSummary(totalDomains: 64);

  @override
  Future<AnalyticsSnapshot> getAnalyticsSnapshot({int days = 30}) async => analytics;

  @override
  Future<void> pruneActivityOlderThan(int days) async {}

  @override
  Future<void> clearActivityHistory() async {
    analytics = const AnalyticsSnapshot();
  }

  @override
  Future<void> openVpnSettings() async {}

  @override
  Future<void> openPrivateDnsSettings() async {}

  @override
  Future<bool> requestNotificationPermission() async => true;

  @override
  Future<bool> hasPin() async => false;

  @override
  Future<bool> setPin(String pin, {String? trustedContactHint}) async => true;

  @override
  Future<bool> verifyPin(String pin) async => true;

  @override
  Future<bool> clearPin(String currentPin) async => true;

  @override
  Future<void> forceClearPinForRecovery() async {}

  @override
  Future<String?> getTrustedContactHint() async => null;

  @override
  Future<bool> canUseBiometrics() async => false;

  @override
  Future<({bool authenticated, String? error})> authenticateBiometrics({
    String title = '',
    String subtitle = '',
  }) async =>
      (authenticated: true, error: null);

  @override
  Future<bool> exportTextFile(String filename, String content) async => true;

  @override
  Future<String?> importTextFile() async => null;

  @override
  Future<Map<String, String>?> consumePendingBlockedSite() async => null;

  @override
  Future<AppRuntimeInfo> getAppInfo() async => const AppRuntimeInfo();

  @override
  Future<void> scheduleBlocklistUpdates({required bool wifiOnly}) async {}

  AppUpdateCheckResult? nextUpdateResult;
  AppUpdateDownloadResult nextDownloadResult = const AppUpdateDownloadResult(
    success: true,
    needsInstallPermission: false,
    installerLaunched: true,
    message: 'Update verified and installer launched.',
  );
  int downloadCalls = 0;

  @override
  Future<String?> consumePendingOpenRoute() async => null;

  @override
  Future<UpdateInstallSource> getUpdateInstallSource() async =>
      const UpdateInstallSource();

  @override
  Future<void> saveAppUpdateConfig({
    required String manifestUrl,
    required bool autoCheck,
  }) async {}

  @override
  Future<AppUpdateCheckResult> checkForAppUpdate({String? manifestUrl}) async {
    return nextUpdateResult ??
        const AppUpdateCheckResult(
          success: true,
          updateAvailable: false,
          currentVersionCode: 1,
          currentVersionName: '1.0.0',
        );
  }

  @override
  Future<AppUpdateDownloadResult> downloadAndInstallUpdate({
    required String apkUrl,
    required String expectedSha256,
  }) async {
    downloadCalls++;
    return nextDownloadResult;
  }

  @override
  Future<bool> launchPendingUpdateInstaller() async => true;

  @override
  Future<bool> canRequestPackageInstalls() async => true;

  @override
  Future<void> openInstallPermissionSettings() async {}

  @override
  Future<void> openExternalUrl(String url) async {}

  List<InstalledAppInfo> mockInstalledApps = const [
    InstalledAppInfo(
      packageName: 'com.google.android.youtube',
      appName: 'YouTube',
    ),
    InstalledAppInfo(
      packageName: 'com.instagram.android',
      appName: 'Instagram',
    ),
  ];

  AppBlockerPermissions mockAppPermissions = const AppBlockerPermissions(
    hasUsageAccess: false,
    hasOverlayPermission: false,
    launchMonitorActive: false,
  );

  @override
  Future<List<InstalledAppInfo>> getInstalledApps() async => mockInstalledApps;

  @override
  Future<AppBlockerPermissions> getAppBlockerPermissions() async =>
      mockAppPermissions;

  @override
  Future<void> openUsageAccessSettings() async {}

  @override
  Future<void> openOverlayPermissionSettings() async {}

  void dispose() => _events.close();
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  testWidgets('onboarding -> dashboard -> protection toggle -> 5-tab navigation', (tester) async {
    final db = InMemoryAppDatabase();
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

    await _pumpFrames(tester);

    // First launch lands on Onboarding Screen 1
    expect(find.text('Protect your digital life'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await _pumpFrames(tester);
    expect(find.text('Take control of your internet'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await _pumpFrames(tester);
    expect(find.text('Privacy comes first'), findsOneWidget);

    // Affirmative consent checkbox starts unchecked (not preselected)
    final consentBox = find.byKey(const ValueKey('onboarding_policy_checkbox'));
    await tester.ensureVisible(consentBox);
    await _pumpFrames(tester);
    await tester.tap(consentBox);
    await _pumpFrames(tester);

    await tester.tap(find.text('Get Started'));
    await _pumpFrames(tester);

    // Dashboard visible with Disconnected state
    expect(find.text('Protection Off'), findsOneWidget);
    expect(find.text('Wi-Fi'), findsOneWidget);

    // Tap main protection toggle button -> separate VPN Usage Disclosure dialog appears first
    await tester.tap(find.byKey(const ValueKey('protection_toggle_button')));
    await _pumpFrames(tester);
    expect(find.text('VPN Usage Disclosure'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('vpn_disclosure_accept_button')));
    await _pumpFrames(tester);

    expect(bridge.startCalls, 1);
    expect(find.text('Protected'), findsOneWidget);

    // Switch to Filters tab
    await tester.tap(find.text('Filters'));
    await _pumpFrames(tester);
    expect(find.text('DEFAULT PROTECTION CATEGORIES'), findsOneWidget);
    expect(find.text('Adult & Pornography'), findsOneWidget);

    // Switch to Activity tab (empty state when 0 real events)
    await tester.tap(find.text('Activity'));
    await _pumpFrames(tester);
    expect(find.text('No protection activity recorded yet'), findsOneWidget);

    // Switch to Focus tab
    await tester.tap(find.text('Focus'));
    await _pumpFrames(tester);
    expect(find.text('Focus & Wellbeing'), findsOneWidget);
    expect(find.text('Study Mode'), findsWidgets);

    // Switch to Settings tab and toggle Dark theme
    await tester.tap(find.text('Settings'));
    await _pumpFrames(tester);
    expect(find.text('PROTECTION'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -250));
    await _pumpFrames(tester);
    await tester.tap(find.text('Dark'));
    await _pumpFrames(tester);

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.dark);

    bridge.dispose();
  });

  testWidgets('custom rule addition validates and syncs to native bridge', (tester) async {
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
    await _pumpFrames(tester);

    router.push('/custom-rules');
    await _pumpFrames(tester);

    await tester.tap(find.text('Block Domain'));
    await _pumpFrames(tester);

    await tester.enterText(
      find.byKey(const ValueKey('rule_domain_field')),
      'https://Distracting.Example.com/feed',
    );
    await tester.tap(find.text('Add Rule'));
    await _pumpFrames(tester);

    expect(find.text('distracting.example.com'), findsOneWidget);
    final blockRules = bridge.lastReloadedConfig?['blockRules'] as List?;
    expect(blockRules, isNotNull);
    expect(blockRules!.first['domain'], 'distracting.example.com');

    bridge.dispose();
  });
}
