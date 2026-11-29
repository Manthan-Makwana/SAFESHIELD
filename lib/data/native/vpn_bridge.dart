import 'dart:async';
import 'package:flutter/services.dart';
import 'package:safeshield/domain/models/app_block_rule.dart';
import 'package:safeshield/domain/models/app_update_models.dart';
import 'package:safeshield/domain/models/vpn_status.dart';

class BlocklistUpdateResponse {
  const BlocklistUpdateResponse({
    required this.success,
    required this.totalDomains,
    required this.updatedSources,
    required this.failedSources,
    required this.message,
  });

  final bool success;
  final int totalDomains;
  final int updatedSources;
  final List<String> failedSources;
  final String message;

  factory BlocklistUpdateResponse.fromMap(Map<Object?, Object?> map) {
    return BlocklistUpdateResponse(
      success: (map['success'] as bool?) ?? false,
      totalDomains: (map['totalDomains'] as num?)?.toInt() ?? 0,
      updatedSources: (map['updatedSources'] as num?)?.toInt() ?? 0,
      failedSources: ((map['failedSources'] as List<Object?>?) ?? const [])
          .whereType<String>()
          .toList(),
      message: (map['message'] as String?) ?? '',
    );
  }
}

class AppRuntimeInfo {
  const AppRuntimeInfo({
    this.versionName = '1.0.0',
    this.versionCode = 1,
    this.sdkInt = 34,
    this.androidRelease = '14',
    this.deviceModel = 'Android',
  });

  final String versionName;
  final int versionCode;
  final int sdkInt;
  final String androidRelease;
  final String deviceModel;

  factory AppRuntimeInfo.fromMap(Map<Object?, Object?> map) {
    return AppRuntimeInfo(
      versionName: (map['versionName'] as String?) ?? '1.0.0',
      versionCode: (map['versionCode'] as num?)?.toInt() ?? 1,
      sdkInt: (map['sdkInt'] as num?)?.toInt() ?? 34,
      androidRelease: (map['androidRelease'] as String?) ?? '14',
      deviceModel: (map['deviceModel'] as String?) ?? 'Android',
    );
  }
}

abstract class VpnBridge {
  Stream<Map<Object?, Object?>> get nativeEvents;
  Future<VpnStatus> getVpnState();
  Future<bool> prepareAndStartVpn();
  Future<bool> stopVpn();
  Future<bool> reloadRules(Map<String, Object?> config);
  Future<BlocklistUpdateResponse> updateBlocklistsNow({List<String>? sourceIds});
  Future<BlocklistMetaSummary> getBlocklistMeta();
  Future<AnalyticsSnapshot> getAnalyticsSnapshot({int days = 30});
  Future<void> pruneActivityOlderThan(int days);
  Future<void> clearActivityHistory();
  Future<void> openVpnSettings();
  Future<void> openPrivateDnsSettings();
  Future<bool> requestNotificationPermission();
  Future<bool> hasPin();
  Future<bool> setPin(String pin, {String? trustedContactHint});
  Future<bool> verifyPin(String pin);
  Future<bool> clearPin(String currentPin);
  Future<void> forceClearPinForRecovery();
  Future<String?> getTrustedContactHint();
  Future<bool> canUseBiometrics();
  Future<({bool authenticated, String? error})> authenticateBiometrics({
    String title,
    String subtitle,
  });
  Future<bool> exportTextFile(String filename, String content);
  Future<String?> importTextFile();
  Future<Map<String, String>?> consumePendingBlockedSite();
  Future<String?> consumePendingOpenRoute();
  Future<AppRuntimeInfo> getAppInfo();
  Future<void> scheduleBlocklistUpdates({required bool wifiOnly});
  Future<UpdateInstallSource> getUpdateInstallSource();
  Future<void> saveAppUpdateConfig({
    required String manifestUrl,
    required bool autoCheck,
  });
  Future<AppUpdateCheckResult> checkForAppUpdate({String? manifestUrl});
  Future<AppUpdateDownloadResult> downloadAndInstallUpdate({
    required String apkUrl,
    required String expectedSha256,
  });
  Future<bool> launchPendingUpdateInstaller();
  Future<bool> canRequestPackageInstalls();
  Future<void> openInstallPermissionSettings();
  Future<void> openExternalUrl(String url);
  Future<List<InstalledAppInfo>> getInstalledApps();
  Future<AppBlockerPermissions> getAppBlockerPermissions();
  Future<void> openUsageAccessSettings();
  Future<void> openOverlayPermissionSettings();
}

class MethodChannelVpnBridge implements VpnBridge {
  MethodChannelVpnBridge({
    void Function(String domain, String categoryId)? onBlockedSiteOpened,
    void Function(String route)? onOpenRouteRequested,
  }) {
    _methodChannel.setMethodCallHandler((call) async {
      if (call.method == 'onBlockedSiteOpened' && call.arguments is Map) {
        final args = call.arguments as Map<Object?, Object?>;
        final domain = args['domain'] as String?;
        final categoryId = (args['categoryId'] as String?) ?? 'unknown';
        if (domain != null && onBlockedSiteOpened != null) {
          onBlockedSiteOpened(domain, categoryId);
        }
      } else if (call.method == 'onOpenRouteRequested' && call.arguments is String) {
        final route = call.arguments as String;
        if (onOpenRouteRequested != null) {
          onOpenRouteRequested(route);
        }
      }
    });
  }

  static const MethodChannel _methodChannel =
      MethodChannel('com.safeshield.safeshield/vpn');
  static const EventChannel _eventChannel =
      EventChannel('com.safeshield.safeshield/events');

  @override
  Stream<Map<Object?, Object?>> get nativeEvents => _eventChannel
      .receiveBroadcastStream()
      .where((event) => event is Map)
      .cast<Map<Object?, Object?>>();

  @override
  Future<VpnStatus> getVpnState() async {
    final res = await _methodChannel.invokeMapMethod<Object?, Object?>('getVpnState');
    return VpnStatus.fromMap(res ?? const {});
  }

  @override
  Future<bool> prepareAndStartVpn() async {
    return (await _methodChannel.invokeMethod<bool>('prepareAndStartVpn')) ?? false;
  }

  @override
  Future<bool> stopVpn() async {
    return (await _methodChannel.invokeMethod<bool>('stopVpn')) ?? false;
  }

  @override
  Future<bool> reloadRules(Map<String, Object?> config) async {
    return (await _methodChannel.invokeMethod<bool>('reloadRules', config)) ?? false;
  }

  @override
  Future<BlocklistUpdateResponse> updateBlocklistsNow({List<String>? sourceIds}) async {
    final res = await _methodChannel.invokeMapMethod<Object?, Object?>(
      'updateBlocklistsNow',
      sourceIds == null ? null : {'sourceIds': sourceIds},
    );
    return BlocklistUpdateResponse.fromMap(res ?? const {});
  }

  @override
  Future<BlocklistMetaSummary> getBlocklistMeta() async {
    final res = await _methodChannel.invokeMapMethod<Object?, Object?>('getBlocklistMeta');
    return BlocklistMetaSummary.fromMap(res ?? const {});
  }

  @override
  Future<AnalyticsSnapshot> getAnalyticsSnapshot({int days = 30}) async {
    final res = await _methodChannel.invokeMapMethod<Object?, Object?>(
      'getAnalyticsSnapshot',
      {'days': days},
    );
    return AnalyticsSnapshot.fromMap(res ?? const {});
  }

  @override
  Future<void> pruneActivityOlderThan(int days) async {
    await _methodChannel.invokeMethod<bool>('pruneActivityOlderThan', {'days': days});
  }

  @override
  Future<void> clearActivityHistory() async {
    await _methodChannel.invokeMethod<bool>('clearActivityHistory');
  }

  @override
  Future<void> openVpnSettings() async {
    await _methodChannel.invokeMethod<bool>('openVpnSettings');
  }

  @override
  Future<void> openPrivateDnsSettings() async {
    await _methodChannel.invokeMethod<bool>('openPrivateDnsSettings');
  }

  @override
  Future<bool> requestNotificationPermission() async {
    return (await _methodChannel.invokeMethod<bool>('requestNotificationPermission')) ?? false;
  }

  @override
  Future<bool> hasPin() async {
    return (await _methodChannel.invokeMethod<bool>('hasPin')) ?? false;
  }

  @override
  Future<bool> setPin(String pin, {String? trustedContactHint}) async {
    return (await _methodChannel.invokeMethod<bool>('setPin', {
          'pin': pin,
          'trustedContactHint': trustedContactHint,
        })) ??
        false;
  }

  @override
  Future<bool> verifyPin(String pin) async {
    return (await _methodChannel.invokeMethod<bool>('verifyPin', {'pin': pin})) ?? false;
  }

  @override
  Future<bool> clearPin(String currentPin) async {
    return (await _methodChannel.invokeMethod<bool>('clearPin', {'pin': currentPin})) ?? false;
  }

  @override
  Future<void> forceClearPinForRecovery() async {
    await _methodChannel.invokeMethod<bool>('forceClearPinForRecovery');
  }

  @override
  Future<String?> getTrustedContactHint() async {
    return _methodChannel.invokeMethod<String>('getTrustedContactHint');
  }

  @override
  Future<bool> canUseBiometrics() async {
    return (await _methodChannel.invokeMethod<bool>('canUseBiometrics')) ?? false;
  }

  @override
  Future<({bool authenticated, String? error})> authenticateBiometrics({
    String title = 'Unlock SafeShield Settings',
    String subtitle = 'Authenticate to modify Strict Mode settings',
  }) async {
    final res = await _methodChannel.invokeMapMethod<Object?, Object?>(
      'authenticateBiometrics',
      {'title': title, 'subtitle': subtitle},
    );
    return (
      authenticated: (res?['authenticated'] as bool?) ?? false,
      error: res?['error'] as String?,
    );
  }

  @override
  Future<bool> exportTextFile(String filename, String content) async {
    return (await _methodChannel.invokeMethod<bool>('exportTextFile', {
          'filename': filename,
          'content': content,
        })) ??
        false;
  }

  @override
  Future<String?> importTextFile() async {
    return _methodChannel.invokeMethod<String>('importTextFile');
  }

  @override
  Future<Map<String, String>?> consumePendingBlockedSite() async {
    final res = await _methodChannel.invokeMapMethod<Object?, Object?>('consumePendingBlockedSite');
    if (res == null) return null;
    final domain = res['domain'] as String?;
    if (domain == null) return null;
    return {
      'domain': domain,
      'categoryId': (res['categoryId'] as String?) ?? 'unknown',
    };
  }

  @override
  Future<String?> consumePendingOpenRoute() async {
    return _methodChannel.invokeMethod<String>('consumePendingOpenRoute');
  }

  @override
  Future<AppRuntimeInfo> getAppInfo() async {
    final res = await _methodChannel.invokeMapMethod<Object?, Object?>('getAppInfo');
    return AppRuntimeInfo.fromMap(res ?? const {});
  }

  @override
  Future<void> scheduleBlocklistUpdates({required bool wifiOnly}) async {
    await _methodChannel.invokeMethod<bool>('scheduleBlocklistUpdates', {
      'wifiOnly': wifiOnly,
    });
  }

  @override
  Future<UpdateInstallSource> getUpdateInstallSource() async {
    final res = await _methodChannel.invokeMapMethod<Object?, Object?>('getUpdateInstallSource');
    return UpdateInstallSource.fromMap(res ?? const {});
  }

  @override
  Future<void> saveAppUpdateConfig({
    required String manifestUrl,
    required bool autoCheck,
  }) async {
    await _methodChannel.invokeMethod<bool>('saveAppUpdateConfig', {
      'manifestUrl': manifestUrl,
      'autoCheck': autoCheck,
    });
  }

  @override
  Future<AppUpdateCheckResult> checkForAppUpdate({String? manifestUrl}) async {
    final res = await _methodChannel.invokeMapMethod<Object?, Object?>(
      'checkForAppUpdate',
      manifestUrl == null ? null : {'manifestUrl': manifestUrl},
    );
    return AppUpdateCheckResult.fromMap(res ?? const {});
  }

  @override
  Future<AppUpdateDownloadResult> downloadAndInstallUpdate({
    required String apkUrl,
    required String expectedSha256,
  }) async {
    final res = await _methodChannel.invokeMapMethod<Object?, Object?>(
      'downloadAndInstallUpdate',
      {'apkUrl': apkUrl, 'sha256': expectedSha256},
    );
    return AppUpdateDownloadResult.fromMap(res ?? const {});
  }

  @override
  Future<bool> launchPendingUpdateInstaller() async {
    return (await _methodChannel.invokeMethod<bool>('launchPendingUpdateInstaller')) ?? false;
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    return (await _methodChannel.invokeMethod<bool>('canRequestPackageInstalls')) ?? false;
  }

  @override
  Future<void> openInstallPermissionSettings() async {
    await _methodChannel.invokeMethod<bool>('openInstallPermissionSettings');
  }

  @override
  Future<void> openExternalUrl(String url) async {
    await _methodChannel.invokeMethod<bool>('openExternalUrl', {'url': url});
  }

  @override
  Future<List<InstalledAppInfo>> getInstalledApps() async {
    final res = await _methodChannel.invokeListMethod<Object?>('getInstalledApps');
    if (res == null) return const [];
    return res
        .whereType<Map<Object?, Object?>>()
        .map(InstalledAppInfo.fromMap)
        .where((app) => app.packageName.isNotEmpty)
        .toList();
  }

  @override
  Future<AppBlockerPermissions> getAppBlockerPermissions() async {
    final res = await _methodChannel.invokeMapMethod<Object?, Object?>('getAppBlockerPermissions');
    return AppBlockerPermissions.fromMap(res ?? const {});
  }

  @override
  Future<void> openUsageAccessSettings() async {
    await _methodChannel.invokeMethod<bool>('openUsageAccessSettings');
  }

  @override
  Future<void> openOverlayPermissionSettings() async {
    await _methodChannel.invokeMethod<bool>('openOverlayPermissionSettings');
  }
}
