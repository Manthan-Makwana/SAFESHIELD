enum AppBlockScope {
  always('always', 'Always Blocked'),
  focusOnly('focus_only', 'During Focus Mode');

  const AppBlockScope(this.id, this.label);
  final String id;
  final String label;

  static AppBlockScope fromId(String? id) {
    for (final v in values) {
      if (v.id == id) return v;
    }
    return AppBlockScope.always;
  }
}

class AppBlockRule {
  const AppBlockRule({
    required this.packageName,
    required this.appName,
    this.scope = AppBlockScope.always,
    this.blockLaunch = true,
    this.blockNetwork = true,
    this.domains = const [],
    this.enabled = true,
    required this.createdAtMs,
  });

  final String packageName;
  final String appName;
  final AppBlockScope scope;
  final bool blockLaunch;
  final bool blockNetwork;
  final List<String> domains;
  final bool enabled;
  final int createdAtMs;

  AppBlockRule copyWith({
    String? packageName,
    String? appName,
    AppBlockScope? scope,
    bool? blockLaunch,
    bool? blockNetwork,
    List<String>? domains,
    bool? enabled,
    int? createdAtMs,
  }) {
    return AppBlockRule(
      packageName: packageName ?? this.packageName,
      appName: appName ?? this.appName,
      scope: scope ?? this.scope,
      blockLaunch: blockLaunch ?? this.blockLaunch,
      blockNetwork: blockNetwork ?? this.blockNetwork,
      domains: domains ?? this.domains,
      enabled: enabled ?? this.enabled,
      createdAtMs: createdAtMs ?? this.createdAtMs,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'package_name': packageName,
      'app_name': appName,
      'scope': scope.id,
      'block_launch': blockLaunch ? 1 : 0,
      'block_network': blockNetwork ? 1 : 0,
      'domains_csv': domains.join(','),
      'enabled': enabled ? 1 : 0,
      'created_at_ms': createdAtMs,
    };
  }

  factory AppBlockRule.fromDbMap(Map<String, Object?> map) {
    final csv = (map['domains_csv'] as String?) ?? '';
    return AppBlockRule(
      packageName: (map['package_name'] as String?) ?? '',
      appName: (map['app_name'] as String?) ?? '',
      scope: AppBlockScope.fromId(map['scope'] as String?),
      blockLaunch: ((map['block_launch'] as num?)?.toInt() ?? 1) == 1,
      blockNetwork: ((map['block_network'] as num?)?.toInt() ?? 1) == 1,
      domains: csv.split(',').where((s) => s.isNotEmpty).toList(),
      enabled: ((map['enabled'] as num?)?.toInt() ?? 1) == 1,
      createdAtMs: (map['created_at_ms'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toNativeMap() {
    return {
      'packageName': packageName,
      'appName': appName,
      'scope': scope.id,
      'blockLaunch': blockLaunch,
      'blockNetwork': blockNetwork,
      'domains': domains,
      'enabled': enabled,
    };
  }
}

class InstalledAppInfo {
  const InstalledAppInfo({
    required this.packageName,
    required this.appName,
    this.isSystemApp = false,
  });

  final String packageName;
  final String appName;
  final bool isSystemApp;

  factory InstalledAppInfo.fromMap(Map<Object?, Object?> map) {
    return InstalledAppInfo(
      packageName: (map['packageName'] as String?) ?? '',
      appName: (map['appName'] as String?) ?? '',
      isSystemApp: (map['isSystemApp'] as bool?) ?? false,
    );
  }
}

class AppBlockerPermissions {
  const AppBlockerPermissions({
    this.hasUsageAccess = false,
    this.hasOverlayPermission = false,
    this.launchMonitorActive = false,
  });

  final bool hasUsageAccess;
  final bool hasOverlayPermission;
  final bool launchMonitorActive;

  bool get isReadyForLaunchBlocking => hasUsageAccess && hasOverlayPermission;

  factory AppBlockerPermissions.fromMap(Map<Object?, Object?> map) {
    return AppBlockerPermissions(
      hasUsageAccess: (map['hasUsageAccess'] as bool?) ?? false,
      hasOverlayPermission: (map['hasOverlayPermission'] as bool?) ?? false,
      launchMonitorActive: (map['launchMonitorActive'] as bool?) ?? false,
    );
  }
}
