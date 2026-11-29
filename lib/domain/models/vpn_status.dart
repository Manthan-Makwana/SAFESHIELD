enum VpnProtectionState {
  disconnected,
  connecting,
  protected,
  reconnecting,
  disconnecting,
  permissionRequired,
  error;

  static VpnProtectionState fromWire(String? raw) {
    switch (raw) {
      case 'connecting':
        return VpnProtectionState.connecting;
      case 'protected':
        return VpnProtectionState.protected;
      case 'reconnecting':
        return VpnProtectionState.reconnecting;
      case 'disconnecting':
        return VpnProtectionState.disconnecting;
      case 'permission_required':
        return VpnProtectionState.permissionRequired;
      case 'error':
        return VpnProtectionState.error;
      default:
        return VpnProtectionState.disconnected;
    }
  }

  bool get isActive =>
      this == VpnProtectionState.protected || this == VpnProtectionState.reconnecting;

  bool get isTransitioning =>
      this == VpnProtectionState.connecting ||
      this == VpnProtectionState.disconnecting;
}

class VpnStatus {
  const VpnStatus({
    this.state = VpnProtectionState.disconnected,
    this.sessionStartedAtMs,
    this.networkType = 'Checking...',
    this.privateDnsActive = false,
    this.privateDnsHost,
    this.todayBlockedCount = 0,
    this.errorCode,
    this.errorMessage,
  });

  final VpnProtectionState state;
  final int? sessionStartedAtMs;
  final String networkType;
  final bool privateDnsActive;
  final String? privateDnsHost;
  final int todayBlockedCount;
  final String? errorCode;
  final String? errorMessage;

  factory VpnStatus.fromMap(Map<Object?, Object?> map) {
    return VpnStatus(
      state: VpnProtectionState.fromWire(map['state'] as String?),
      sessionStartedAtMs: (map['sessionStartedAtMs'] as num?)?.toInt(),
      networkType: (map['networkType'] as String?) ?? 'Unknown',
      privateDnsActive: (map['privateDnsActive'] as bool?) ?? false,
      privateDnsHost: map['privateDnsHost'] as String?,
      todayBlockedCount: (map['todayBlockedCount'] as num?)?.toInt() ?? 0,
      errorCode: map['errorCode'] as String?,
      errorMessage: map['errorMessage'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    final wire = switch (state) {
      VpnProtectionState.disconnected => 'disconnected',
      VpnProtectionState.connecting => 'connecting',
      VpnProtectionState.protected => 'protected',
      VpnProtectionState.reconnecting => 'reconnecting',
      VpnProtectionState.disconnecting => 'disconnecting',
      VpnProtectionState.permissionRequired => 'permission_required',
      VpnProtectionState.error => 'error',
    };
    return {
      'type': 'status',
      'state': wire,
      'sessionStartedAtMs': sessionStartedAtMs,
      'networkType': networkType,
      'privateDnsActive': privateDnsActive,
      'privateDnsHost': privateDnsHost,
      'todayBlockedCount': todayBlockedCount,
      'errorCode': errorCode,
      'errorMessage': errorMessage,
    };
  }

  VpnStatus copyWith({
    VpnProtectionState? state,
    int? sessionStartedAtMs,
    bool clearSessionStart = false,
    String? networkType,
    bool? privateDnsActive,
    String? privateDnsHost,
    int? todayBlockedCount,
    String? errorCode,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VpnStatus(
      state: state ?? this.state,
      sessionStartedAtMs:
          clearSessionStart ? null : (sessionStartedAtMs ?? this.sessionStartedAtMs),
      networkType: networkType ?? this.networkType,
      privateDnsActive: privateDnsActive ?? this.privateDnsActive,
      privateDnsHost: privateDnsHost ?? this.privateDnsHost,
      todayBlockedCount: todayBlockedCount ?? this.todayBlockedCount,
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class BlockedEvent {
  const BlockedEvent({
    required this.id,
    required this.timestampMs,
    required this.domain,
    required this.categoryId,
    required this.reason,
  });

  final int id;
  final int timestampMs;
  final String domain;
  final String categoryId;
  final String reason;

  factory BlockedEvent.fromMap(Map<Object?, Object?> map) {
    return BlockedEvent(
      id: (map['id'] as num?)?.toInt() ?? 0,
      timestampMs: (map['timestampMs'] as num?)?.toInt() ?? 0,
      domain: (map['domain'] as String?) ?? '',
      categoryId: (map['categoryId'] as String?) ?? '',
      reason: (map['reason'] as String?) ?? '',
    );
  }
}

class DailyStatPoint {
  const DailyStatPoint({required this.dateKey, required this.count});
  final String dateKey;
  final int count;
}

class VpnSessionRecord {
  const VpnSessionRecord({
    required this.startedAtMs,
    required this.endedAtMs,
    required this.durationSeconds,
    required this.networkType,
  });

  final int startedAtMs;
  final int endedAtMs;
  final int durationSeconds;
  final String networkType;

  factory VpnSessionRecord.fromMap(Map<Object?, Object?> map) {
    return VpnSessionRecord(
      startedAtMs: (map['startedAtMs'] as num?)?.toInt() ?? 0,
      endedAtMs: (map['endedAtMs'] as num?)?.toInt() ?? 0,
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
      networkType: (map['networkType'] as String?) ?? 'Unknown',
    );
  }
}

class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    this.todayBlocked = 0,
    this.weekBlocked = 0,
    this.monthBlocked = 0,
    this.dailySeries = const [],
    this.categoryTotals = const {},
    this.totalSessionSeconds = 0,
    this.sessions = const [],
    this.recentEvents = const [],
  });

  final int todayBlocked;
  final int weekBlocked;
  final int monthBlocked;
  final List<DailyStatPoint> dailySeries;
  final Map<String, int> categoryTotals;
  final int totalSessionSeconds;
  final List<VpnSessionRecord> sessions;
  final List<BlockedEvent> recentEvents;

  factory AnalyticsSnapshot.fromMap(Map<Object?, Object?> map) {
    final seriesRaw = (map['dailySeries'] as List<Object?>?) ?? const [];
    final dailySeries = seriesRaw.whereType<Map<Object?, Object?>>().map((e) {
      return DailyStatPoint(
        dateKey: (e['date'] as String?) ?? '',
        count: (e['count'] as num?)?.toInt() ?? 0,
      );
    }).toList();

    final catRaw = (map['categoryTotals'] as Map<Object?, Object?>?) ?? const {};
    final categoryTotals = <String, int>{};
    for (final entry in catRaw.entries) {
      if (entry.key is String && entry.value is num) {
        categoryTotals[entry.key! as String] = (entry.value! as num).toInt();
      }
    }

    final sessionsRaw = (map['sessions'] as List<Object?>?) ?? const [];
    final sessions = sessionsRaw
        .whereType<Map<Object?, Object?>>()
        .map(VpnSessionRecord.fromMap)
        .toList();

    final eventsRaw = (map['recentEvents'] as List<Object?>?) ?? const [];
    final recentEvents = eventsRaw
        .whereType<Map<Object?, Object?>>()
        .map(BlockedEvent.fromMap)
        .toList();

    return AnalyticsSnapshot(
      todayBlocked: (map['todayBlocked'] as num?)?.toInt() ?? 0,
      weekBlocked: (map['weekBlocked'] as num?)?.toInt() ?? 0,
      monthBlocked: (map['monthBlocked'] as num?)?.toInt() ?? 0,
      dailySeries: dailySeries,
      categoryTotals: categoryTotals,
      totalSessionSeconds: (map['totalSessionSeconds'] as num?)?.toInt() ?? 0,
      sessions: sessions,
      recentEvents: recentEvents,
    );
  }
}

class BlocklistSourceStatus {
  const BlocklistSourceStatus({
    required this.sourceId,
    required this.categoryId,
    required this.url,
    required this.license,
    required this.lastUpdatedMs,
    required this.domainCount,
    required this.status,
    this.errorMessage,
  });

  final String sourceId;
  final String categoryId;
  final String url;
  final String license;
  final int lastUpdatedMs;
  final int domainCount;
  final String status;
  final String? errorMessage;

  factory BlocklistSourceStatus.fromMap(Map<Object?, Object?> map) {
    return BlocklistSourceStatus(
      sourceId: (map['sourceId'] as String?) ?? '',
      categoryId: (map['categoryId'] as String?) ?? '',
      url: (map['url'] as String?) ?? '',
      license: (map['license'] as String?) ?? '',
      lastUpdatedMs: (map['lastUpdatedMs'] as num?)?.toInt() ?? 0,
      domainCount: (map['domainCount'] as num?)?.toInt() ?? 0,
      status: (map['status'] as String?) ?? 'ready',
      errorMessage: map['errorMessage'] as String?,
    );
  }
}

class BlocklistMetaSummary {
  const BlocklistMetaSummary({
    this.lastUpdatedMs = 0,
    this.totalDomains = 0,
    this.sources = const [],
  });

  final int lastUpdatedMs;
  final int totalDomains;
  final List<BlocklistSourceStatus> sources;

  factory BlocklistMetaSummary.fromMap(Map<Object?, Object?> map) {
    final sourcesRaw = (map['sources'] as List<Object?>?) ?? const [];
    return BlocklistMetaSummary(
      lastUpdatedMs: (map['lastUpdatedMs'] as num?)?.toInt() ?? 0,
      totalDomains: (map['totalDomains'] as num?)?.toInt() ?? 0,
      sources: sourcesRaw
          .whereType<Map<Object?, Object?>>()
          .map(BlocklistSourceStatus.fromMap)
          .toList(),
    );
  }
}
