import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:safeshield/core/constants/category_catalog.dart';
import 'package:safeshield/domain/models/app_block_rule.dart';
import 'package:safeshield/domain/models/app_settings.dart';
import 'package:safeshield/domain/models/filter_category.dart';
import 'package:safeshield/domain/models/focus_models.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._(this._db);

  static const int currentVersion = 4;
  final Database _db;

  static Future<AppDatabase> open({
    String? customPath,
    DatabaseFactory? factory,
  }) async {
    final dbPath = customPath ?? p.join(await getDatabasesPath(), 'safeshield_app.db');
    final dbFactory = factory ?? databaseFactory;
    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: currentVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return AppDatabase._(db);
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS category_preferences (
        category_id TEXT PRIMARY KEY,
        enabled INTEGER NOT NULL,
        updated_at_ms INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_rules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        domain TEXT NOT NULL,
        rule_type TEXT NOT NULL,
        include_subdomains INTEGER NOT NULL DEFAULT 1,
        note TEXT,
        created_at_ms INTEGER NOT NULL,
        expires_at_ms INTEGER,
        UNIQUE(domain, rule_type)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS focus_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        preset TEXT NOT NULL,
        start_minutes INTEGER NOT NULL,
        end_minutes INTEGER NOT NULL,
        weekdays_csv TEXT NOT NULL,
        categories_csv TEXT NOT NULL,
        custom_domains_csv TEXT NOT NULL,
        enabled INTEGER NOT NULL DEFAULT 1
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS focus_session (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        is_active INTEGER NOT NULL DEFAULT 0,
        preset TEXT NOT NULL,
        started_at_ms INTEGER,
        expires_at_ms INTEGER,
        categories_csv TEXT NOT NULL,
        custom_domains_csv TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS false_positive_reports (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        domain TEXT NOT NULL,
        category_id TEXT NOT NULL,
        comment TEXT,
        created_at_ms INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS consent_records (
        doc_key TEXT PRIMARY KEY,
        version TEXT NOT NULL,
        accepted_at_ms INTEGER NOT NULL,
        withdrawn_at_ms INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_block_rules (
        package_name TEXT PRIMARY KEY,
        app_name TEXT NOT NULL,
        scope TEXT NOT NULL DEFAULT 'always',
        block_launch INTEGER NOT NULL DEFAULT 1,
        block_network INTEGER NOT NULL DEFAULT 1,
        domains_csv TEXT NOT NULL DEFAULT '',
        enabled INTEGER NOT NULL DEFAULT 1,
        created_at_ms INTEGER NOT NULL
      )
    ''');

    await _seedDefaults(db);
  }

  static Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS false_positive_reports (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          domain TEXT NOT NULL,
          category_id TEXT NOT NULL,
          comment TEXT,
          created_at_ms INTEGER NOT NULL
        )
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS consent_records (
          doc_key TEXT PRIMARY KEY,
          version TEXT NOT NULL,
          accepted_at_ms INTEGER NOT NULL,
          withdrawn_at_ms INTEGER
        )
      ''');
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_block_rules (
          package_name TEXT PRIMARY KEY,
          app_name TEXT NOT NULL,
          scope TEXT NOT NULL DEFAULT 'always',
          block_launch INTEGER NOT NULL DEFAULT 1,
          block_network INTEGER NOT NULL DEFAULT 1,
          domains_csv TEXT NOT NULL DEFAULT '',
          enabled INTEGER NOT NULL DEFAULT 1,
          created_at_ms INTEGER NOT NULL
        )
      ''');
    }
  }

  static Future<void> _seedDefaults(Database db) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch();
    for (final cat in CategoryCatalog.all) {
      batch.insert(
        'category_preferences',
        {
          'category_id': cat.id,
          'enabled': cat.defaultEnabled ? 1 : 0,
          'updated_at_ms': now,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    batch.insert(
      'focus_session',
      {
        'id': 1,
        'is_active': 0,
        'preset': FocusModePreset.study.id,
        'started_at_ms': null,
        'expires_at_ms': null,
        'categories_csv': 'social_media,gaming,distractions',
        'custom_domains_csv': '',
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    await batch.commit(noResult: true);
  }

  Future<void> close() => _db.close();

  // ---------------- Settings ----------------

  Future<AppSettings> loadSettings() async {
    final rows = await _db.query('settings');
    final map = <String, String>{
      for (final row in rows) row['key'] as String: row['value'] as String,
    };

    ThemeMode parseTheme(String? v) {
      switch (v) {
        case 'light':
          return ThemeMode.light;
        case 'dark':
          return ThemeMode.dark;
        default:
          return ThemeMode.system;
      }
    }

    return AppSettings(
      onboardingCompleted: map['onboarding_completed'] == '1',
      themeMode: parseTheme(map['theme_mode']),
      reducedMotion: map['reduced_motion'] == '1',
      languageCode: map['language_code'] ?? 'en',
      dnsProviderId: map['dns_provider_id'] ?? 'cloudflare_family',
      useDoh: map['use_doh'] == '1',
      customDnsPrimary: map['custom_dns_primary'] ?? '',
      customDnsSecondary: map['custom_dns_secondary'] ?? '',
      safeSearchEnabled: map['safe_search'] != '0',
      youtubeRestrictedEnabled: map['youtube_restricted'] == '1',
      useNxDomain: map['use_nxdomain'] != '0',
      detailedLoggingEnabled: map['detailed_logging'] == '1',
      blockedAlertsEnabled: map['blocked_alerts'] == '1',
      retentionDays: int.tryParse(map['retention_days'] ?? '') ?? 30,
      strictModeEnabled: map['strict_mode'] == '1',
      biometricUnlockEnabled: map['biometric_unlock'] == '1',
      autoUpdateWifiOnly: map['auto_update_wifi_only'] != '0',
      updateManifestUrl: map['update_manifest_url'] ?? '',
      autoCheckAppUpdates: map['auto_check_app_updates'] != '0',
      acceptedTermsVersion: map['accepted_terms_version'] ?? '',
      acceptedTermsAtMs: int.tryParse(map['accepted_terms_at_ms'] ?? ''),
      acknowledgedPrivacyVersion: map['acknowledged_privacy_version'] ?? '',
      acknowledgedPrivacyAtMs:
          int.tryParse(map['acknowledged_privacy_at_ms'] ?? ''),
      acceptedVpnDisclosureVersion: map['accepted_vpn_disclosure_version'] ?? '',
      acceptedVpnDisclosureAtMs:
          int.tryParse(map['accepted_vpn_disclosure_at_ms'] ?? ''),
      detailedLoggingConsentAtMs:
          int.tryParse(map['detailed_logging_consent_at_ms'] ?? ''),
    );
  }

  Future<void> saveSettings(AppSettings s) async {
    final themeStr = switch (s.themeMode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    final pairs = <String, String>{
      'onboarding_completed': s.onboardingCompleted ? '1' : '0',
      'theme_mode': themeStr,
      'reduced_motion': s.reducedMotion ? '1' : '0',
      'language_code': s.languageCode,
      'dns_provider_id': s.dnsProviderId,
      'use_doh': s.useDoh ? '1' : '0',
      'custom_dns_primary': s.customDnsPrimary,
      'custom_dns_secondary': s.customDnsSecondary,
      'safe_search': s.safeSearchEnabled ? '1' : '0',
      'youtube_restricted': s.youtubeRestrictedEnabled ? '1' : '0',
      'use_nxdomain': s.useNxDomain ? '1' : '0',
      'detailed_logging': s.detailedLoggingEnabled ? '1' : '0',
      'blocked_alerts': s.blockedAlertsEnabled ? '1' : '0',
      'retention_days': s.retentionDays.toString(),
      'strict_mode': s.strictModeEnabled ? '1' : '0',
      'biometric_unlock': s.biometricUnlockEnabled ? '1' : '0',
      'auto_update_wifi_only': s.autoUpdateWifiOnly ? '1' : '0',
      'update_manifest_url': s.updateManifestUrl,
      'auto_check_app_updates': s.autoCheckAppUpdates ? '1' : '0',
      'accepted_terms_version': s.acceptedTermsVersion,
      'accepted_terms_at_ms': s.acceptedTermsAtMs?.toString() ?? '',
      'acknowledged_privacy_version': s.acknowledgedPrivacyVersion,
      'acknowledged_privacy_at_ms': s.acknowledgedPrivacyAtMs?.toString() ?? '',
      'accepted_vpn_disclosure_version': s.acceptedVpnDisclosureVersion,
      'accepted_vpn_disclosure_at_ms':
          s.acceptedVpnDisclosureAtMs?.toString() ?? '',
      'detailed_logging_consent_at_ms':
          s.detailedLoggingConsentAtMs?.toString() ?? '',
    };
    final batch = _db.batch();
    for (final entry in pairs.entries) {
      batch.insert(
        'settings',
        {'key': entry.key, 'value': entry.value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    if (s.acceptedTermsVersion.isNotEmpty && s.acceptedTermsAtMs != null) {
      batch.insert(
        'consent_records',
        {
          'doc_key': 'terms',
          'version': s.acceptedTermsVersion,
          'accepted_at_ms': s.acceptedTermsAtMs,
          'withdrawn_at_ms': null,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    if (s.acknowledgedPrivacyVersion.isNotEmpty &&
        s.acknowledgedPrivacyAtMs != null) {
      batch.insert(
        'consent_records',
        {
          'doc_key': 'privacy',
          'version': s.acknowledgedPrivacyVersion,
          'accepted_at_ms': s.acknowledgedPrivacyAtMs,
          'withdrawn_at_ms': null,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    if (s.acceptedVpnDisclosureVersion.isNotEmpty &&
        s.acceptedVpnDisclosureAtMs != null) {
      batch.insert(
        'consent_records',
        {
          'doc_key': 'vpn_disclosure',
          'version': s.acceptedVpnDisclosureVersion,
          'accepted_at_ms': s.acceptedVpnDisclosureAtMs,
          'withdrawn_at_ms': null,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> resetSettingsToRecommended() async {
    await _db.delete('settings');
    await saveSettings(const AppSettings(onboardingCompleted: true));
    await resetCategoriesToRecommended();
  }

  // ---------------- Categories ----------------

  Future<Map<String, bool>> loadCategoryStates() async {
    final rows = await _db.query('category_preferences');
    final map = <String, bool>{
      for (final cat in CategoryCatalog.all) cat.id: cat.defaultEnabled,
    };
    for (final row in rows) {
      final id = row['category_id'] as String;
      map[id] = ((row['enabled'] as num?)?.toInt() ?? 0) == 1;
    }
    return map;
  }

  Future<void> setCategoryEnabled(String categoryId, bool enabled) async {
    await _db.insert(
      'category_preferences',
      {
        'category_id': categoryId,
        'enabled': enabled ? 1 : 0,
        'updated_at_ms': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> resetCategoriesToRecommended() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = _db.batch();
    for (final cat in CategoryCatalog.all) {
      batch.insert(
        'category_preferences',
        {
          'category_id': cat.id,
          'enabled': cat.defaultEnabled ? 1 : 0,
          'updated_at_ms': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // ---------------- Custom Rules ----------------

  Future<List<CustomRule>> loadCustomRules() async {
    final rows = await _db.query(
      'custom_rules',
      orderBy: 'created_at_ms DESC',
    );
    return rows.map(CustomRule.fromDbMap).toList();
  }

  Future<int> upsertCustomRule(CustomRule rule) async {
    return _db.insert(
      'custom_rules',
      rule.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateCustomRule(CustomRule rule) async {
    if (rule.id == null) return;
    await _db.update(
      'custom_rules',
      rule.toDbMap(),
      where: 'id = ?',
      whereArgs: [rule.id],
    );
  }

  Future<void> deleteCustomRule(int id) async {
    await _db.delete('custom_rules', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Focus Mode ----------------

  Future<ActiveFocusSession> loadFocusSession() async {
    final rows = await _db.query('focus_session', where: 'id = 1');
    if (rows.isEmpty) return const ActiveFocusSession();
    final row = rows.first;
    final cats = ((row['categories_csv'] as String?) ?? '')
        .split(',')
        .where((s) => s.isNotEmpty)
        .toSet();
    final doms = ((row['custom_domains_csv'] as String?) ?? '')
        .split(',')
        .where((s) => s.isNotEmpty)
        .toList();
    return ActiveFocusSession(
      isActive: ((row['is_active'] as num?)?.toInt() ?? 0) == 1,
      preset: FocusModePreset.fromId(row['preset'] as String?),
      startedAtMs: (row['started_at_ms'] as num?)?.toInt(),
      expiresAtMs: (row['expires_at_ms'] as num?)?.toInt(),
      categories: cats,
      customDomains: doms,
    );
  }

  Future<void> saveFocusSession(ActiveFocusSession session) async {
    await _db.insert(
      'focus_session',
      {
        'id': 1,
        'is_active': session.isActive ? 1 : 0,
        'preset': session.preset.id,
        'started_at_ms': session.startedAtMs,
        'expires_at_ms': session.expiresAtMs,
        'categories_csv': session.categories.join(','),
        'custom_domains_csv': session.customDomains.join(','),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<FocusSchedule>> loadFocusSchedules() async {
    final rows = await _db.query('focus_schedules', orderBy: 'id ASC');
    return rows.map(FocusSchedule.fromDbMap).toList();
  }

  Future<int> saveFocusSchedule(FocusSchedule schedule) async {
    if (schedule.id != null) {
      await _db.update(
        'focus_schedules',
        schedule.toDbMap(),
        where: 'id = ?',
        whereArgs: [schedule.id],
      );
      return schedule.id!;
    }
    return _db.insert('focus_schedules', schedule.toDbMap());
  }

  Future<void> deleteFocusSchedule(int id) async {
    await _db.delete('focus_schedules', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- False Positive Reports ----------------

  Future<void> saveFalsePositiveReport({
    required String domain,
    required String categoryId,
    String? comment,
  }) async {
    await _db.insert('false_positive_reports', {
      'domain': domain,
      'category_id': categoryId,
      'comment': comment,
      'created_at_ms': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // ---------------- App Blocker Rules ----------------

  Future<List<AppBlockRule>> loadAppBlockRules() async {
    final rows = await _db.query('app_block_rules', orderBy: 'created_at_ms DESC');
    return rows.map(AppBlockRule.fromDbMap).toList();
  }

  Future<void> upsertAppBlockRule(AppBlockRule rule) async {
    await _db.insert(
      'app_block_rules',
      rule.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteAppBlockRule(String packageName) async {
    await _db.delete(
      'app_block_rules',
      where: 'package_name = ?',
      whereArgs: [packageName],
    );
  }
}
