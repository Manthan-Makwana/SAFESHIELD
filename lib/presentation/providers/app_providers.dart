import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:safeshield/core/constants/app_block_catalog.dart';
import 'package:safeshield/core/constants/category_catalog.dart';
import 'package:safeshield/core/constants/legal_config.dart';
import 'package:safeshield/core/utils/domain_validator.dart';
import 'package:safeshield/data/database/app_database.dart';
import 'package:safeshield/data/native/vpn_bridge.dart';
import 'package:safeshield/domain/models/app_block_rule.dart';
import 'package:safeshield/domain/models/app_settings.dart';
import 'package:safeshield/domain/models/app_update_models.dart';
import 'package:safeshield/domain/models/filter_category.dart';
import 'package:safeshield/domain/models/focus_models.dart';
import 'package:safeshield/domain/models/vpn_status.dart';

class AppState {
  const AppState({
    this.initialized = false,
    this.initStatusText = 'Initializing local database...',
    this.settings = const AppSettings(),
    this.vpnStatus = const VpnStatus(),
    this.categoryStates = const {},
    this.customRules = const [],
    this.appBlockRules = const [],
    this.installedApps = const [],
    this.appBlockerPermissions = const AppBlockerPermissions(),
    this.focusSession = const ActiveFocusSession(),
    this.focusSchedules = const [],
    this.blocklistMeta = const BlocklistMetaSummary(),
    this.analytics = const AnalyticsSnapshot(),
    this.runtimeInfo = const AppRuntimeInfo(),
    this.isUpdatingBlocklists = false,
    this.hasPin = false,
    this.canUseBiometrics = false,
    this.trustedContactHint,
    this.settingsUnlockedUntilMs = 0,
    this.pendingBlockedDomain,
    this.pendingBlockedCategoryId,
    this.pendingOpenRoute,
    this.updateInstallSource = const UpdateInstallSource(),
    this.availableUpdate,
    this.isCheckingAppUpdate = false,
    this.isDownloadingAppUpdate = false,
    this.updateDownloadProgress = 0,
    this.updateNeedsInstallPermission = false,
    this.updateStatusMessage,
  });

  final bool initialized;
  final String initStatusText;
  final AppSettings settings;
  final VpnStatus vpnStatus;
  final Map<String, bool> categoryStates;
  final List<CustomRule> customRules;
  final List<AppBlockRule> appBlockRules;
  final List<InstalledAppInfo> installedApps;
  final AppBlockerPermissions appBlockerPermissions;
  final ActiveFocusSession focusSession;
  final List<FocusSchedule> focusSchedules;
  final BlocklistMetaSummary blocklistMeta;
  final AnalyticsSnapshot analytics;
  final AppRuntimeInfo runtimeInfo;
  final bool isUpdatingBlocklists;
  final bool hasPin;
  final bool canUseBiometrics;
  final String? trustedContactHint;
  final int settingsUnlockedUntilMs;
  final String? pendingBlockedDomain;
  final String? pendingBlockedCategoryId;
  final String? pendingOpenRoute;
  final UpdateInstallSource updateInstallSource;
  final AppUpdateCheckResult? availableUpdate;
  final bool isCheckingAppUpdate;
  final bool isDownloadingAppUpdate;
  final int updateDownloadProgress;
  final bool updateNeedsInstallPermission;
  final String? updateStatusMessage;

  bool get isSettingsLocked {
    if (!settings.strictModeEnabled || !hasPin) return false;
    return DateTime.now().millisecondsSinceEpoch > settingsUnlockedUntilMs;
  }

  bool get hasAcceptedMandatoryPolicies =>
      settings.acceptedTermsVersion == LegalConfig.termsVersion &&
      settings.acknowledgedPrivacyVersion == LegalConfig.privacyPolicyVersion;

  bool get hasAcceptedVpnDisclosure =>
      settings.acceptedVpnDisclosureVersion == LegalConfig.vpnDisclosureVersion;

  bool get needsPolicyUpdateAck =>
      settings.onboardingCompleted && !hasAcceptedMandatoryPolicies;

  int get activeCategoryCount =>
      categoryStates.values.where((enabled) => enabled).length;

  List<FilterCategoryState> get categories {
    return CategoryCatalog.all.map((def) {
      return FilterCategoryState(
        definition: def,
        enabled: categoryStates[def.id] ?? def.defaultEnabled,
        blockedCount: analytics.categoryTotals[def.id] ?? 0,
      );
    }).toList();
  }

  AppState copyWith({
    bool? initialized,
    String? initStatusText,
    AppSettings? settings,
    VpnStatus? vpnStatus,
    Map<String, bool>? categoryStates,
    List<CustomRule>? customRules,
    List<AppBlockRule>? appBlockRules,
    List<InstalledAppInfo>? installedApps,
    AppBlockerPermissions? appBlockerPermissions,
    ActiveFocusSession? focusSession,
    List<FocusSchedule>? focusSchedules,
    BlocklistMetaSummary? blocklistMeta,
    AnalyticsSnapshot? analytics,
    AppRuntimeInfo? runtimeInfo,
    bool? isUpdatingBlocklists,
    bool? hasPin,
    bool? canUseBiometrics,
    String? trustedContactHint,
    int? settingsUnlockedUntilMs,
    String? pendingBlockedDomain,
    String? pendingBlockedCategoryId,
    bool clearPendingBlocked = false,
    String? pendingOpenRoute,
    bool clearPendingOpenRoute = false,
    UpdateInstallSource? updateInstallSource,
    AppUpdateCheckResult? availableUpdate,
    bool? isCheckingAppUpdate,
    bool? isDownloadingAppUpdate,
    int? updateDownloadProgress,
    bool? updateNeedsInstallPermission,
    String? updateStatusMessage,
    bool clearUpdateStatusMessage = false,
  }) {
    return AppState(
      initialized: initialized ?? this.initialized,
      initStatusText: initStatusText ?? this.initStatusText,
      settings: settings ?? this.settings,
      vpnStatus: vpnStatus ?? this.vpnStatus,
      categoryStates: categoryStates ?? this.categoryStates,
      customRules: customRules ?? this.customRules,
      appBlockRules: appBlockRules ?? this.appBlockRules,
      installedApps: installedApps ?? this.installedApps,
      appBlockerPermissions: appBlockerPermissions ?? this.appBlockerPermissions,
      focusSession: focusSession ?? this.focusSession,
      focusSchedules: focusSchedules ?? this.focusSchedules,
      blocklistMeta: blocklistMeta ?? this.blocklistMeta,
      analytics: analytics ?? this.analytics,
      runtimeInfo: runtimeInfo ?? this.runtimeInfo,
      isUpdatingBlocklists: isUpdatingBlocklists ?? this.isUpdatingBlocklists,
      hasPin: hasPin ?? this.hasPin,
      canUseBiometrics: canUseBiometrics ?? this.canUseBiometrics,
      trustedContactHint: trustedContactHint ?? this.trustedContactHint,
      settingsUnlockedUntilMs: settingsUnlockedUntilMs ?? this.settingsUnlockedUntilMs,
      pendingBlockedDomain: clearPendingBlocked
          ? null
          : (pendingBlockedDomain ?? this.pendingBlockedDomain),
      pendingBlockedCategoryId: clearPendingBlocked
          ? null
          : (pendingBlockedCategoryId ?? this.pendingBlockedCategoryId),
      pendingOpenRoute: clearPendingOpenRoute
          ? null
          : (pendingOpenRoute ?? this.pendingOpenRoute),
      updateInstallSource: updateInstallSource ?? this.updateInstallSource,
      availableUpdate: availableUpdate ?? this.availableUpdate,
      isCheckingAppUpdate: isCheckingAppUpdate ?? this.isCheckingAppUpdate,
      isDownloadingAppUpdate:
          isDownloadingAppUpdate ?? this.isDownloadingAppUpdate,
      updateDownloadProgress:
          updateDownloadProgress ?? this.updateDownloadProgress,
      updateNeedsInstallPermission:
          updateNeedsInstallPermission ?? this.updateNeedsInstallPermission,
      updateStatusMessage: clearUpdateStatusMessage
          ? null
          : (updateStatusMessage ?? this.updateStatusMessage),
    );
  }
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('AppDatabase must be overridden in ProviderScope');
});

final vpnBridgeProvider = Provider<VpnBridge>((ref) {
  throw UnimplementedError('VpnBridge must be overridden in ProviderScope');
});

final appControllerProvider =
    NotifierProvider<AppController, AppState>(AppController.new);

class AppController extends Notifier<AppState> {
  StreamSubscription<Map<Object?, Object?>>? _eventsSub;
  Timer? _focusEvaluationTimer;

  AppDatabase get _db => ref.read(appDatabaseProvider);
  VpnBridge get _bridge => ref.read(vpnBridgeProvider);

  @override
  AppState build() {
    ref.onDispose(() {
      _eventsSub?.cancel();
      _focusEvaluationTimer?.cancel();
    });
    return const AppState();
  }

  Future<void> initialize() async {
    if (state.initialized) return;

    state = state.copyWith(initStatusText: 'Loading preferences and local rules...');
    final settings = await _db.loadSettings();
    final categories = await _db.loadCategoryStates();
    final rules = await _db.loadCustomRules();
    final appBlockRules = await _db.loadAppBlockRules();
    final focusSession = await _db.loadFocusSession();
    final focusSchedules = await _db.loadFocusSchedules();

    state = state.copyWith(
      initStatusText: 'Connecting to native protection service...',
      settings: settings,
      categoryStates: categories,
      customRules: rules,
      appBlockRules: appBlockRules,
      focusSession: _expireFocusIfNeeded(focusSession),
      focusSchedules: focusSchedules,
    );

    VpnStatus vpnStatus = const VpnStatus();
    BlocklistMetaSummary meta = const BlocklistMetaSummary();
    AnalyticsSnapshot analytics = const AnalyticsSnapshot();
    AppRuntimeInfo runtimeInfo = const AppRuntimeInfo();
    bool hasPin = false;
    bool canBio = false;
    String? hint;
    Map<String, String>? pendingBlocked;
    String? pendingRoute;
    UpdateInstallSource installSource = const UpdateInstallSource();
    AppBlockerPermissions appPermissions = const AppBlockerPermissions();

    try {
      vpnStatus = await _bridge.getVpnState();
      meta = await _bridge.getBlocklistMeta();
      analytics = await _bridge.getAnalyticsSnapshot(days: 30);
      runtimeInfo = await _bridge.getAppInfo();
      hasPin = await _bridge.hasPin();
      canBio = await _bridge.canUseBiometrics();
      hint = await _bridge.getTrustedContactHint();
      pendingBlocked = await _bridge.consumePendingBlockedSite();
      pendingRoute = await _bridge.consumePendingOpenRoute();
      installSource = await _bridge.getUpdateInstallSource();
      appPermissions = await _bridge.getAppBlockerPermissions();
    } catch (_) {
      // Safe fallback in isolated unit/widget test hosts without Android channel
    }

    final effectiveSettings = settings.updateManifestUrl.isEmpty &&
            installSource.savedManifestUrl.isNotEmpty
        ? settings.copyWith(updateManifestUrl: installSource.savedManifestUrl)
        : settings;

    state = state.copyWith(
      initialized: true,
      initStatusText: 'Ready',
      settings: effectiveSettings,
      vpnStatus: vpnStatus,
      blocklistMeta: meta,
      analytics: analytics,
      runtimeInfo: runtimeInfo,
      hasPin: hasPin,
      canUseBiometrics: canBio,
      trustedContactHint: hint,
      pendingBlockedDomain: pendingBlocked?['domain'],
      pendingBlockedCategoryId: pendingBlocked?['categoryId'],
      pendingOpenRoute: pendingRoute,
      updateInstallSource: installSource,
      appBlockerPermissions: appPermissions,
    );

    _listenNativeEvents();
    await _syncRulesToNative();

    try {
      await _bridge.saveAppUpdateConfig(
        manifestUrl: effectiveSettings.updateManifestUrl,
        autoCheck: effectiveSettings.autoCheckAppUpdates,
      );
      if (effectiveSettings.autoCheckAppUpdates &&
          effectiveSettings.updateManifestUrl.isNotEmpty) {
        unawaited(checkForAppUpdates(manual: false));
      }
    } catch (_) {}

    _focusEvaluationTimer?.cancel();
    _focusEvaluationTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _checkFocusExpirationAndSchedules(),
    );
  }

  void _listenNativeEvents() {
    _eventsSub?.cancel();
    try {
      _eventsSub = _bridge.nativeEvents.listen((event) {
        final type = event['type'] as String?;
        if (type == 'status') {
          state = state.copyWith(vpnStatus: VpnStatus.fromMap(event));
        } else if (type == 'blocked_event') {
          final todayCount = (event['todayBlockedCount'] as num?)?.toInt();
          state = state.copyWith(
            vpnStatus: state.vpnStatus.copyWith(
              todayBlockedCount: todayCount ?? (state.vpnStatus.todayBlockedCount + 1),
            ),
          );
        } else if (type == 'update_progress') {
          final pct = (event['percent'] as num?)?.toInt() ?? 0;
          state = state.copyWith(updateDownloadProgress: pct.clamp(0, 100));
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  void clearPendingOpenRoute() {
    state = state.copyWith(clearPendingOpenRoute: true);
  }

  void setPendingBlockedSite(String domain, String categoryId) {
    state = state.copyWith(
      pendingBlockedDomain: domain,
      pendingBlockedCategoryId: categoryId,
    );
  }

  void clearPendingBlockedSite() {
    state = state.copyWith(clearPendingBlocked: true);
  }

  Future<void> completeOnboarding({bool recordPolicyConsent = false}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final next = recordPolicyConsent
        ? state.settings.copyWith(
            onboardingCompleted: true,
            acceptedTermsVersion: LegalConfig.termsVersion,
            acceptedTermsAtMs: now,
            acknowledgedPrivacyVersion: LegalConfig.privacyPolicyVersion,
            acknowledgedPrivacyAtMs: now,
          )
        : state.settings.copyWith(onboardingCompleted: true);
    await _db.saveSettings(next);
    state = state.copyWith(settings: next);
    unawaited(_bridge.requestNotificationPermission().catchError((_) => false));
  }

  Future<void> recordMandatoryPolicyConsent() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final next = state.settings.copyWith(
      acceptedTermsVersion: LegalConfig.termsVersion,
      acceptedTermsAtMs: now,
      acknowledgedPrivacyVersion: LegalConfig.privacyPolicyVersion,
      acknowledgedPrivacyAtMs: now,
    );
    await _db.saveSettings(next);
    state = state.copyWith(settings: next);
  }

  Future<void> recordVpnDisclosureConsent() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final next = state.settings.copyWith(
      acceptedVpnDisclosureVersion: LegalConfig.vpnDisclosureVersion,
      acceptedVpnDisclosureAtMs: now,
    );
    await _db.saveSettings(next);
    state = state.copyWith(settings: next);
  }

  Future<void> resetOnboarding() async {
    final next = state.settings.copyWith(onboardingCompleted: false);
    await _db.saveSettings(next);
    state = state.copyWith(settings: next);
  }

  Future<void> toggleProtection() async {
    if (state.vpnStatus.state.isTransitioning) return;
    if (state.vpnStatus.state.isActive) {
      await _bridge.stopVpn();
    } else {
      await _syncRulesToNative();
      await _bridge.prepareAndStartVpn();
    }
  }

  Future<void> toggleCategory(String categoryId, bool enabled) async {
    final next = Map<String, bool>.from(state.categoryStates)..[categoryId] = enabled;
    await _db.setCategoryEnabled(categoryId, enabled);
    state = state.copyWith(categoryStates: next);
    await _syncRulesToNative();
  }

  Future<void> enableRecommendedProtection() async {
    final next = Map<String, bool>.from(state.categoryStates);
    for (final def in CategoryCatalog.all) {
      if (def.defaultEnabled) {
        next[def.id] = true;
        await _db.setCategoryEnabled(def.id, true);
      }
    }
    state = state.copyWith(categoryStates: next);
    await _syncRulesToNative();
  }

  Future<void> resetCategoriesToRecommended() async {
    await _db.resetCategoriesToRecommended();
    final next = await _db.loadCategoryStates();
    state = state.copyWith(categoryStates: next);
    await _syncRulesToNative();
  }

  Future<({bool ok, String message})> addCustomRule({
    required String rawDomain,
    required CustomRuleType type,
    bool includeSubdomains = true,
    String? note,
    int? expiresAtMs,
  }) async {
    final normalized = DomainValidator.normalize(rawDomain);
    if (normalized == null) {
      return (ok: false, message: 'Enter a valid domain name (e.g. example.com).');
    }
    final duplicate = state.customRules.any(
      (r) => r.domain == normalized && r.type == type,
    );
    if (duplicate) {
      return (
        ok: false,
        message: '$normalized is already in your ${type == CustomRuleType.allow ? "allowlist" : "blocklist"}.',
      );
    }

    final rule = CustomRule(
      domain: normalized,
      type: type,
      includeSubdomains: includeSubdomains,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
      expiresAtMs: expiresAtMs,
    );
    await _db.upsertCustomRule(rule);
    final updated = await _db.loadCustomRules();
    state = state.copyWith(customRules: updated);
    await _syncRulesToNative();
    return (ok: true, message: 'Added $normalized');
  }

  Future<({bool ok, String message})> editCustomRule(
    CustomRule existing, {
    required String rawDomain,
    required CustomRuleType type,
    required bool includeSubdomains,
    String? note,
    int? expiresAtMs,
  }) async {
    final normalized = DomainValidator.normalize(rawDomain);
    if (normalized == null) {
      return (ok: false, message: 'Enter a valid domain name (e.g. example.com).');
    }
    final duplicate = state.customRules.any(
      (r) => r.id != existing.id && r.domain == normalized && r.type == type,
    );
    if (duplicate) {
      return (ok: false, message: 'A rule for $normalized already exists in that list.');
    }
    final updatedRule = existing.copyWith(
      domain: normalized,
      type: type,
      includeSubdomains: includeSubdomains,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      expiresAtMs: expiresAtMs,
      clearExpiry: expiresAtMs == null,
    );
    await _db.updateCustomRule(updatedRule);
    final updated = await _db.loadCustomRules();
    state = state.copyWith(customRules: updated);
    await _syncRulesToNative();
    return (ok: true, message: 'Updated $normalized');
  }

  Future<void> deleteCustomRule(int id) async {
    await _db.deleteCustomRule(id);
    final updated = await _db.loadCustomRules();
    state = state.copyWith(customRules: updated);
    await _syncRulesToNative();
  }

  Future<({int added, int skipped, int invalid})> bulkImportRules(
    String rawText,
    CustomRuleType type,
  ) async {
    final parsed = DomainValidator.parseBulkInput(rawText);
    var added = 0;
    var skipped = 0;
    final existingSet = state.customRules
        .where((r) => r.type == type)
        .map((r) => r.domain)
        .toSet();
    final now = DateTime.now().millisecondsSinceEpoch;

    for (final domain in parsed.valid) {
      if (existingSet.contains(domain)) {
        skipped++;
        continue;
      }
      await _db.upsertCustomRule(
        CustomRule(
          domain: domain,
          type: type,
          includeSubdomains: true,
          createdAtMs: now,
        ),
      );
      added++;
    }

    final updated = await _db.loadCustomRules();
    state = state.copyWith(customRules: updated);
    await _syncRulesToNative();
    return (added: added, skipped: skipped, invalid: parsed.invalidLines.length);
  }

  Future<bool> exportRulesToFile(CustomRuleType type) async {
    final rules = state.customRules.where((r) => r.type == type).toList();
    final header = '# SafeShield ${type == CustomRuleType.allow ? "Allowlist" : "Blocklist"} Export\n';
    final body = rules.map((r) => r.domain).join('\n');
    final filename = type == CustomRuleType.allow
        ? 'safeshield_allowlist.txt'
        : 'safeshield_blocklist.txt';
    return _bridge.exportTextFile(filename, '$header$body\n');
  }

  Future<({int added, int skipped, int invalid, bool cancelled})> importRulesFromFile(
    CustomRuleType type,
  ) async {
    final content = await _bridge.importTextFile();
    if (content == null) {
      return (added: 0, skipped: 0, invalid: 0, cancelled: true);
    }
    final res = await bulkImportRules(content, type);
    return (added: res.added, skipped: res.skipped, invalid: res.invalid, cancelled: false);
  }

  // ---------------- Focus Mode ----------------

  Future<void> startFocusSession({
    required FocusModePreset preset,
    required int durationMinutes,
    required Set<String> categories,
    required List<String> customDomains,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final expires = now + durationMinutes * 60 * 1000;
    final session = ActiveFocusSession(
      isActive: true,
      preset: preset,
      startedAtMs: now,
      expiresAtMs: expires,
      categories: categories,
      customDomains: customDomains,
    );
    await _db.saveFocusSession(session);
    state = state.copyWith(focusSession: session);
    await _syncRulesToNative();
  }

  Future<void> stopFocusSession() async {
    final session = state.focusSession.copyWith(isActive: false, clearTimes: true);
    await _db.saveFocusSession(session);
    state = state.copyWith(focusSession: session);
    await _syncRulesToNative();
  }

  Future<void> saveFocusSchedule(FocusSchedule schedule) async {
    await _db.saveFocusSchedule(schedule);
    final schedules = await _db.loadFocusSchedules();
    state = state.copyWith(focusSchedules: schedules);
    await _syncRulesToNative();
  }

  Future<void> deleteFocusSchedule(int id) async {
    await _db.deleteFocusSchedule(id);
    final schedules = await _db.loadFocusSchedules();
    state = state.copyWith(focusSchedules: schedules);
    await _syncRulesToNative();
  }

  Future<void> _checkFocusExpirationAndSchedules() async {
    final current = state.focusSession;
    if (current.isActive && current.isExpired) {
      await stopFocusSession();
      return;
    }
    await _syncRulesToNative();
  }

  ActiveFocusSession _expireFocusIfNeeded(ActiveFocusSession session) {
    if (session.isActive && session.isExpired) {
      return session.copyWith(isActive: false, clearTimes: true);
    }
    return session;
  }

  // ---------------- Blocklists & Analytics ----------------

  Future<BlocklistUpdateResponse> updateBlocklistsNow() async {
    state = state.copyWith(isUpdatingBlocklists: true);
    try {
      final response = await _bridge.updateBlocklistsNow();
      final meta = await _bridge.getBlocklistMeta();
      state = state.copyWith(blocklistMeta: meta);
      return response;
    } finally {
      state = state.copyWith(isUpdatingBlocklists: false);
    }
  }

  Future<void> refreshAnalytics() async {
    try {
      final analytics = await _bridge.getAnalyticsSnapshot(days: 30);
      final meta = await _bridge.getBlocklistMeta();
      final vpnStatus = await _bridge.getVpnState();
      state = state.copyWith(
        analytics: analytics,
        blocklistMeta: meta,
        vpnStatus: vpnStatus,
      );
    } catch (_) {}
  }

  Future<void> clearActivityHistory() async {
    await _bridge.clearActivityHistory();
    await refreshAnalytics();
  }

  Future<bool> exportPersonalData() async {
    final payload = {
      'exportedAt': DateTime.now().toIso8601String(),
      'appVersion': state.runtimeInfo.versionName,
      'settings': {
        'dnsProviderId': state.settings.dnsProviderId,
        'useDoh': state.settings.useDoh,
        'safeSearchEnabled': state.settings.safeSearchEnabled,
        'youtubeRestrictedEnabled': state.settings.youtubeRestrictedEnabled,
        'detailedLoggingEnabled': state.settings.detailedLoggingEnabled,
        'retentionDays': state.settings.retentionDays,
      },
      'enabledCategories': state.categoryStates.entries
          .where((e) => e.value)
          .map((e) => e.key)
          .toList(),
      'customRules': state.customRules
          .map((r) => {
                'domain': r.domain,
                'type': r.type.name,
                'includeSubdomains': r.includeSubdomains,
              })
          .toList(),
      'analyticsSummary': {
        'todayBlocked': state.analytics.todayBlocked,
        'weekBlocked': state.analytics.weekBlocked,
        'monthBlocked': state.analytics.monthBlocked,
        'categoryTotals': state.analytics.categoryTotals,
      },
    };
    const encoder = JsonEncoder.withIndent('  ');
    return _bridge.exportTextFile('safeshield_data_export.json', encoder.convert(payload));
  }

  // ---------------- Inbuilt App Updater ----------------

  Future<void> saveAppUpdateSettings({
    required String manifestUrl,
    required bool autoCheck,
  }) async {
    final trimmed = manifestUrl.trim();
    final next = state.settings.copyWith(
      updateManifestUrl: trimmed,
      autoCheckAppUpdates: autoCheck,
    );
    await _db.saveSettings(next);
    state = state.copyWith(settings: next, clearUpdateStatusMessage: true);
    try {
      await _bridge.saveAppUpdateConfig(
        manifestUrl: trimmed,
        autoCheck: autoCheck,
      );
      final src = await _bridge.getUpdateInstallSource();
      state = state.copyWith(updateInstallSource: src);
    } catch (_) {}
  }

  Future<AppUpdateCheckResult> checkForAppUpdates({bool manual = true}) async {
    state = state.copyWith(
      isCheckingAppUpdate: true,
      clearUpdateStatusMessage: manual,
    );
    try {
      final url = state.settings.updateManifestUrl;
      final res = await _bridge.checkForAppUpdate(manifestUrl: url);
      final src = await _bridge.getUpdateInstallSource();
      state = state.copyWith(
        availableUpdate: res,
        updateInstallSource: src,
        isCheckingAppUpdate: false,
        updateStatusMessage: res.success
            ? (res.updateAvailable
                ? 'SafeShield v${res.manifest?.latestVersionName} is available.'
                : 'You are on the latest version (v${res.currentVersionName}).')
            : (manual ? res.errorMessage : null),
      );
      return res;
    } catch (e) {
      final fallback = AppUpdateCheckResult(
        success: false,
        updateAvailable: false,
        currentVersionCode: state.runtimeInfo.versionCode,
        currentVersionName: state.runtimeInfo.versionName,
        errorMessage: e.toString(),
      );
      state = state.copyWith(
        isCheckingAppUpdate: false,
        updateStatusMessage: manual ? 'Unable to check for updates right now.' : null,
      );
      return fallback;
    }
  }

  Future<void> downloadAndInstallAppUpdate() async {
    final manifest = state.availableUpdate?.manifest;
    if (manifest == null) return;

    if (state.updateInstallSource.isPlayStore) {
      await _bridge.openExternalUrl(
        'https://play.google.com/store/apps/details?id=com.safeshield.safeshield',
      );
      return;
    }

    state = state.copyWith(
      isDownloadingAppUpdate: true,
      updateDownloadProgress: 0,
      updateNeedsInstallPermission: false,
      updateStatusMessage: 'Downloading and verifying update...',
    );

    try {
      final res = await _bridge.downloadAndInstallUpdate(
        apkUrl: manifest.apkUrl,
        expectedSha256: manifest.sha256,
      );
      state = state.copyWith(
        isDownloadingAppUpdate: false,
        updateDownloadProgress: res.success ? 100 : 0,
        updateNeedsInstallPermission: res.needsInstallPermission,
        updateStatusMessage: res.message,
      );
    } catch (e) {
      state = state.copyWith(
        isDownloadingAppUpdate: false,
        updateDownloadProgress: 0,
        updateStatusMessage: 'Update failed: $e',
      );
    }
  }

  Future<void> openInstallPermissionSettings() async {
    await _bridge.openInstallPermissionSettings();
  }

  Future<void> retryLaunchPendingInstaller() async {
    final launched = await _bridge.launchPendingUpdateInstaller();
    if (launched) {
      state = state.copyWith(
        updateNeedsInstallPermission: false,
        updateStatusMessage: 'Android installer launched.',
      );
    } else {
      final canInstall = await _bridge.canRequestPackageInstalls();
      state = state.copyWith(
        updateNeedsInstallPermission: !canInstall,
        updateStatusMessage: canInstall
            ? 'No verified downloaded APK found. Tap Download & Install Update.'
            : 'Please enable "Allow from this source" in Android settings first.',
      );
    }
  }

  // ---------------- Settings & Strict Mode ----------------

  Future<void> updateSettings(AppSettings next) async {
    var effectiveNext = next;
    if (next.detailedLoggingEnabled != state.settings.detailedLoggingEnabled) {
      effectiveNext = next.detailedLoggingEnabled
          ? next.copyWith(
              detailedLoggingConsentAtMs: DateTime.now().millisecondsSinceEpoch,
            )
          : next.copyWith(clearDetailedLoggingConsent: true);
    }
    final previousRetention = state.settings.retentionDays;
    await _db.saveSettings(effectiveNext);
    state = state.copyWith(settings: effectiveNext);
    if (effectiveNext.retentionDays != previousRetention) {
      await _bridge.pruneActivityOlderThan(effectiveNext.retentionDays);
    }
    await _bridge.scheduleBlocklistUpdates(
      wifiOnly: effectiveNext.autoUpdateWifiOnly,
    );
    await _syncRulesToNative();
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      updateSettings(state.settings.copyWith(themeMode: mode));

  Future<void> setReducedMotion(bool reduced) =>
      updateSettings(state.settings.copyWith(reducedMotion: reduced));

  Future<void> setLanguageCode(String code) =>
      updateSettings(state.settings.copyWith(languageCode: code));

  Future<bool> setStrictPin(String pin, {String? trustedContactHint}) async {
    final ok = await _bridge.setPin(pin, trustedContactHint: trustedContactHint);
    if (ok) {
      final next = state.settings.copyWith(strictModeEnabled: true);
      await _db.saveSettings(next);
      state = state.copyWith(
        settings: next,
        hasPin: true,
        trustedContactHint: trustedContactHint,
        settingsUnlockedUntilMs: DateTime.now().millisecondsSinceEpoch + 10 * 60 * 1000,
      );
    }
    return ok;
  }

  Future<bool> verifyAndUnlockWithPin(String pin) async {
    final ok = await _bridge.verifyPin(pin);
    if (ok) {
      state = state.copyWith(
        settingsUnlockedUntilMs: DateTime.now().millisecondsSinceEpoch + 10 * 60 * 1000,
      );
    }
    return ok;
  }

  Future<bool> unlockWithBiometrics() async {
    final res = await _bridge.authenticateBiometrics();
    if (res.authenticated) {
      state = state.copyWith(
        settingsUnlockedUntilMs: DateTime.now().millisecondsSinceEpoch + 10 * 60 * 1000,
      );
      return true;
    }
    return false;
  }

  Future<bool> disableStrictModeWithPin(String pin) async {
    final cleared = await _bridge.clearPin(pin);
    if (!cleared) return false;
    final next = state.settings.copyWith(
      strictModeEnabled: false,
      biometricUnlockEnabled: false,
    );
    await _db.saveSettings(next);
    state = state.copyWith(settings: next, hasPin: false);
    return true;
  }

  Future<void> completePinRecovery() async {
    await _bridge.forceClearPinForRecovery();
    final next = state.settings.copyWith(
      strictModeEnabled: false,
      biometricUnlockEnabled: false,
    );
    await _db.saveSettings(next);
    state = state.copyWith(settings: next, hasPin: false);
  }

  Future<void> submitFalsePositiveReport({
    required String domain,
    required String categoryId,
    String? comment,
    required bool allowDomainNow,
  }) async {
    await _db.saveFalsePositiveReport(
      domain: domain,
      categoryId: categoryId,
      comment: comment,
    );
    if (allowDomainNow) {
      await addCustomRule(
        rawDomain: domain,
        type: CustomRuleType.allow,
        includeSubdomains: true,
        note: 'Allowed via False-Positive review',
      );
    }
  }

  Future<void> resetAllSettings() async {
    await _db.resetSettingsToRecommended();
    final settings = await _db.loadSettings();
    final categories = await _db.loadCategoryStates();
    state = state.copyWith(settings: settings, categoryStates: categories);
    await _syncRulesToNative();
  }

  // ---------------- App Blocker (Option 1 + Option 2) ----------------

  Future<void> refreshInstalledApps() async {
    try {
      final apps = await _bridge.getInstalledApps();
      state = state.copyWith(installedApps: apps);
    } catch (_) {}
  }

  Future<void> refreshAppBlockerPermissions() async {
    try {
      final perms = await _bridge.getAppBlockerPermissions();
      state = state.copyWith(appBlockerPermissions: perms);
    } catch (_) {}
  }

  Future<void> openUsageAccessSettings() => _bridge.openUsageAccessSettings();

  Future<void> openOverlayPermissionSettings() =>
      _bridge.openOverlayPermissionSettings();

  Future<void> saveAppBlockRule(AppBlockRule rule) async {
    await _db.upsertAppBlockRule(rule);
    final updated = await _db.loadAppBlockRules();
    state = state.copyWith(appBlockRules: updated);
    await _syncRulesToNative();
  }

  Future<void> deleteAppBlockRule(String packageName) async {
    await _db.deleteAppBlockRule(packageName);
    final updated = await _db.loadAppBlockRules();
    state = state.copyWith(appBlockRules: updated);
    await _syncRulesToNative();
  }

  Future<void> quickTogglePresetApp(AppCatalogPreset preset) async {
    final existingIdx =
        state.appBlockRules.indexWhere((r) => r.packageName == preset.packageName);
    if (existingIdx >= 0) {
      final existing = state.appBlockRules[existingIdx];
      await saveAppBlockRule(existing.copyWith(enabled: !existing.enabled));
    } else {
      await saveAppBlockRule(
        AppBlockRule(
          packageName: preset.packageName,
          appName: preset.appName,
          scope: AppBlockScope.always,
          blockLaunch: true,
          blockNetwork: true,
          domains: preset.domains,
          enabled: true,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
  }

  Future<void> _syncRulesToNative() async {
    final enabledCategories = state.categoryStates.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();

    final allowRules = state.customRules
        .where((r) => r.type == CustomRuleType.allow)
        .map((r) => r.toNativeMap())
        .toList();
    final blockRules = state.customRules
        .where((r) => r.type == CustomRuleType.block)
        .map((r) => r.toNativeMap())
        .toList();
    final existingCustomDomains = {
      for (final r in state.customRules) r.domain,
    };

    // Merge active manual Focus session AND any active FocusSchedule
    final now = DateTime.now();
    final activeSchedules = state.focusSchedules.where((s) => s.isActiveAt(now)).toList();
    final sessionActive = state.focusSession.isActive && !state.focusSession.isExpired;

    final focusCategories = <String>{
      if (sessionActive) ...state.focusSession.categories,
      for (final sched in activeSchedules) ...sched.categories,
    };
    final focusDomains = <String>{
      if (sessionActive) ...state.focusSession.customDomains,
      for (final sched in activeSchedules) ...sched.customDomains,
    };

    // Merge Option 1 DNS network domains from enabled App Blocker rules
    for (final appRule in state.appBlockRules) {
      if (!appRule.enabled || !appRule.blockNetwork) continue;
      final candidateDomains = appRule.domains.isNotEmpty
          ? appRule.domains
          : AppBlockCatalog.domainsForPackage(appRule.packageName);
      for (final raw in candidateDomains) {
        final norm = DomainValidator.normalize(raw);
        if (norm == null) continue;
        if (appRule.scope == AppBlockScope.always) {
          if (!existingCustomDomains.contains(norm)) {
            existingCustomDomains.add(norm);
            blockRules.add({
              'domain': norm,
              'includeSubdomains': true,
              'expiresAtMs': null,
            });
          }
        } else {
          focusDomains.add(norm);
        }
      }
    }

    final focusActive = sessionActive || activeSchedules.isNotEmpty;
    final focusModeName = sessionActive
        ? state.focusSession.preset.title
        : (activeSchedules.isNotEmpty ? activeSchedules.first.name : '');

    try {
      await _bridge.reloadRules({
        'enabledCategories': enabledCategories,
        'allowRules': allowRules,
        'blockRules': blockRules,
        'appBlockRules': state.appBlockRules.map((r) => r.toNativeMap()).toList(),
        'focusActive': focusActive,
        'focusModeName': focusModeName,
        'focusCategories': focusCategories.toList(),
        'focusDomains': focusDomains.toList(),
        'focusExpiresAtMs': sessionActive ? state.focusSession.expiresAtMs : null,
        'safeSearchEnabled': state.settings.safeSearchEnabled,
        'youtubeRestrictedEnabled': state.settings.youtubeRestrictedEnabled,
        'detailedLoggingEnabled': state.settings.detailedLoggingEnabled,
        'blockedAlertsEnabled': state.settings.blockedAlertsEnabled,
        'useNxDomain': state.settings.useNxDomain,
        'dnsProviderId': state.settings.dnsProviderId,
        'useDoh': state.settings.useDoh,
        'customDnsPrimary': state.settings.customDnsPrimary,
        'customDnsSecondary': state.settings.customDnsSecondary,
      });
      final perms = await _bridge.getAppBlockerPermissions();
      state = state.copyWith(appBlockerPermissions: perms);
    } catch (_) {
      // Safe no-op in tests without native host
    }
  }
}
