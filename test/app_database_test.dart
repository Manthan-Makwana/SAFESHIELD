import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeshield/core/constants/category_catalog.dart';
import 'package:safeshield/data/database/app_database.dart';
import 'package:safeshield/domain/models/app_block_rule.dart';
import 'package:safeshield/domain/models/app_settings.dart';
import 'package:safeshield/domain/models/filter_category.dart';
import 'package:safeshield/domain/models/focus_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('seeds default protection categories and persists settings across reopen', () async {
    final db = await AppDatabase.open(
      customPath: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );

    final cats = await db.loadCategoryStates();
    for (final def in CategoryCatalog.all) {
      expect(cats[def.id], def.defaultEnabled);
    }

    const updated = AppSettings(
      onboardingCompleted: true,
      themeMode: ThemeMode.dark,
      dnsProviderId: 'cleanbrowsing_family',
      useDoh: true,
      detailedLoggingEnabled: true,
      retentionDays: 90,
      languageCode: 'es',
    );
    await db.saveSettings(updated);

    final reloaded = await db.loadSettings();
    expect(reloaded.onboardingCompleted, isTrue);
    expect(reloaded.themeMode, ThemeMode.dark);
    expect(reloaded.dnsProviderId, 'cleanbrowsing_family');
    expect(reloaded.useDoh, isTrue);
    expect(reloaded.detailedLoggingEnabled, isTrue);
    expect(reloaded.retentionDays, 90);
    expect(reloaded.languageCode, 'es');

    await db.close();
  });

  test('custom rules and focus schedules persist cleanly', () async {
    final db = await AppDatabase.open(
      customPath: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );

    final id = await db.upsertCustomRule(
      CustomRule(
        domain: 'example.com',
        type: CustomRuleType.allow,
        includeSubdomains: true,
        note: 'Trusted',
        createdAtMs: 123456,
      ),
    );
    expect(id, greaterThan(0));

    final rules = await db.loadCustomRules();
    expect(rules.length, 1);
    expect(rules.first.domain, 'example.com');
    expect(rules.first.type, CustomRuleType.allow);

    await db.saveFocusSchedule(
      const FocusSchedule(
        name: 'Deep Work',
        preset: FocusModePreset.work,
        startMinutes: 540,
        endMinutes: 720,
        weekdays: {1, 2, 3, 4, 5},
        categories: {'social_media', 'gaming'},
        customDomains: ['news.example.com'],
      ),
    );

    final schedules = await db.loadFocusSchedules();
    expect(schedules.length, 1);
    expect(schedules.first.name, 'Deep Work');
    expect(schedules.first.weekdays, {1, 2, 3, 4, 5});

    await db.close();
  });

  test('migrates v1 database cleanly to v2 adding false_positive_reports', () async {
    final v1Db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE category_preferences (category_id TEXT PRIMARY KEY, enabled INTEGER NOT NULL, updated_at_ms INTEGER NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE custom_rules (id INTEGER PRIMARY KEY AUTOINCREMENT, domain TEXT NOT NULL, rule_type TEXT NOT NULL, include_subdomains INTEGER NOT NULL DEFAULT 1, note TEXT, created_at_ms INTEGER NOT NULL, expires_at_ms INTEGER, UNIQUE(domain, rule_type))',
          );
          await db.execute(
            'CREATE TABLE focus_schedules (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, preset TEXT NOT NULL, start_minutes INTEGER NOT NULL, end_minutes INTEGER NOT NULL, weekdays_csv TEXT NOT NULL, categories_csv TEXT NOT NULL, custom_domains_csv TEXT NOT NULL, enabled INTEGER NOT NULL DEFAULT 1)',
          );
          await db.execute(
            'CREATE TABLE focus_session (id INTEGER PRIMARY KEY CHECK (id = 1), is_active INTEGER NOT NULL DEFAULT 0, preset TEXT NOT NULL, started_at_ms INTEGER, expires_at_ms INTEGER, categories_csv TEXT NOT NULL, custom_domains_csv TEXT NOT NULL)',
          );
        },
      ),
    );
    await v1Db.close();

    // Note: inMemoryDatabasePath creates a fresh in-memory DB per open, so test with file path in temp
    final tempDbPath = '${(await databaseFactoryFfi.getDatabasesPath())}/mig_test_${DateTime.now().microsecondsSinceEpoch}.db';
    final oldDb = await databaseFactoryFfi.openDatabase(
      tempDbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
          await db.insert('settings', {'key': 'onboarding_completed', 'value': '1'});
        },
      ),
    );
    await oldDb.close();

    final upgraded = await AppDatabase.open(
      customPath: tempDbPath,
      factory: databaseFactoryFfi,
    );
    final settings = await upgraded.loadSettings();
    expect(settings.onboardingCompleted, isTrue);

    await upgraded.saveFalsePositiveReport(
      domain: 'legit.example.org',
      categoryId: 'scams',
      comment: 'Verified safe',
    );

    // Verify v3 consent_records persistence
    await upgraded.saveSettings(
      settings.copyWith(
        acceptedTermsVersion: '2.1',
        acceptedTermsAtMs: 1700000000000,
        acknowledgedPrivacyVersion: '2.1',
        acknowledgedPrivacyAtMs: 1700000000000,
        acceptedVpnDisclosureVersion: '2.1',
        acceptedVpnDisclosureAtMs: 1700000001000,
      ),
    );
    final withConsent = await upgraded.loadSettings();
    expect(withConsent.acceptedTermsVersion, '2.1');
    expect(withConsent.acknowledgedPrivacyVersion, '2.1');
    expect(withConsent.acceptedVpnDisclosureVersion, '2.1');

    // Verify v4 app_block_rules migration & persistence
    await upgraded.upsertAppBlockRule(
      const AppBlockRule(
        packageName: 'com.google.android.youtube',
        appName: 'YouTube',
        scope: AppBlockScope.always,
        blockLaunch: true,
        blockNetwork: true,
        domains: ['youtube.com', 'googlevideo.com'],
        enabled: true,
        createdAtMs: 1700000002000,
      ),
    );
    final appRules = await upgraded.loadAppBlockRules();
    expect(appRules.length, 1);
    expect(appRules.first.packageName, 'com.google.android.youtube');
    expect(appRules.first.domains, ['youtube.com', 'googlevideo.com']);

    await upgraded.deleteAppBlockRule('com.google.android.youtube');
    expect(await upgraded.loadAppBlockRules(), isEmpty);

    await upgraded.close();
  });
}
