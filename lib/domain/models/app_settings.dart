import 'package:flutter/material.dart';

class AppSettings {
  const AppSettings({
    this.onboardingCompleted = false,
    this.themeMode = ThemeMode.system,
    this.reducedMotion = false,
    this.languageCode = 'en',
    this.dnsProviderId = 'cloudflare_family',
    this.useDoh = false,
    this.customDnsPrimary = '',
    this.customDnsSecondary = '',
    this.safeSearchEnabled = true,
    this.youtubeRestrictedEnabled = false,
    this.useNxDomain = true,
    this.detailedLoggingEnabled = false,
    this.blockedAlertsEnabled = false,
    this.retentionDays = 30,
    this.strictModeEnabled = false,
    this.biometricUnlockEnabled = false,
    this.autoUpdateWifiOnly = true,
    this.updateManifestUrl = '',
    this.autoCheckAppUpdates = true,
    this.acceptedTermsVersion = '',
    this.acceptedTermsAtMs,
    this.acknowledgedPrivacyVersion = '',
    this.acknowledgedPrivacyAtMs,
    this.acceptedVpnDisclosureVersion = '',
    this.acceptedVpnDisclosureAtMs,
    this.detailedLoggingConsentAtMs,
  });

  final bool onboardingCompleted;
  final ThemeMode themeMode;
  final bool reducedMotion;
  final String languageCode;
  final String dnsProviderId;
  final bool useDoh;
  final String customDnsPrimary;
  final String customDnsSecondary;
  final bool safeSearchEnabled;
  final bool youtubeRestrictedEnabled;
  final bool useNxDomain;
  final bool detailedLoggingEnabled;
  final bool blockedAlertsEnabled;
  final int retentionDays;
  final bool strictModeEnabled;
  final bool biometricUnlockEnabled;
  final bool autoUpdateWifiOnly;
  final String updateManifestUrl;
  final bool autoCheckAppUpdates;

  final String acceptedTermsVersion;
  final int? acceptedTermsAtMs;
  final String acknowledgedPrivacyVersion;
  final int? acknowledgedPrivacyAtMs;
  final String acceptedVpnDisclosureVersion;
  final int? acceptedVpnDisclosureAtMs;
  final int? detailedLoggingConsentAtMs;

  AppSettings copyWith({
    bool? onboardingCompleted,
    ThemeMode? themeMode,
    bool? reducedMotion,
    String? languageCode,
    String? dnsProviderId,
    bool? useDoh,
    String? customDnsPrimary,
    String? customDnsSecondary,
    bool? safeSearchEnabled,
    bool? youtubeRestrictedEnabled,
    bool? useNxDomain,
    bool? detailedLoggingEnabled,
    bool? blockedAlertsEnabled,
    int? retentionDays,
    bool? strictModeEnabled,
    bool? biometricUnlockEnabled,
    bool? autoUpdateWifiOnly,
    String? updateManifestUrl,
    bool? autoCheckAppUpdates,
    String? acceptedTermsVersion,
    int? acceptedTermsAtMs,
    String? acknowledgedPrivacyVersion,
    int? acknowledgedPrivacyAtMs,
    String? acceptedVpnDisclosureVersion,
    int? acceptedVpnDisclosureAtMs,
    int? detailedLoggingConsentAtMs,
    bool clearDetailedLoggingConsent = false,
  }) {
    return AppSettings(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      themeMode: themeMode ?? this.themeMode,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      languageCode: languageCode ?? this.languageCode,
      dnsProviderId: dnsProviderId ?? this.dnsProviderId,
      useDoh: useDoh ?? this.useDoh,
      customDnsPrimary: customDnsPrimary ?? this.customDnsPrimary,
      customDnsSecondary: customDnsSecondary ?? this.customDnsSecondary,
      safeSearchEnabled: safeSearchEnabled ?? this.safeSearchEnabled,
      youtubeRestrictedEnabled:
          youtubeRestrictedEnabled ?? this.youtubeRestrictedEnabled,
      useNxDomain: useNxDomain ?? this.useNxDomain,
      detailedLoggingEnabled:
          detailedLoggingEnabled ?? this.detailedLoggingEnabled,
      blockedAlertsEnabled: blockedAlertsEnabled ?? this.blockedAlertsEnabled,
      retentionDays: retentionDays ?? this.retentionDays,
      strictModeEnabled: strictModeEnabled ?? this.strictModeEnabled,
      biometricUnlockEnabled:
          biometricUnlockEnabled ?? this.biometricUnlockEnabled,
      autoUpdateWifiOnly: autoUpdateWifiOnly ?? this.autoUpdateWifiOnly,
      updateManifestUrl: updateManifestUrl ?? this.updateManifestUrl,
      autoCheckAppUpdates: autoCheckAppUpdates ?? this.autoCheckAppUpdates,
      acceptedTermsVersion: acceptedTermsVersion ?? this.acceptedTermsVersion,
      acceptedTermsAtMs: acceptedTermsAtMs ?? this.acceptedTermsAtMs,
      acknowledgedPrivacyVersion:
          acknowledgedPrivacyVersion ?? this.acknowledgedPrivacyVersion,
      acknowledgedPrivacyAtMs:
          acknowledgedPrivacyAtMs ?? this.acknowledgedPrivacyAtMs,
      acceptedVpnDisclosureVersion:
          acceptedVpnDisclosureVersion ?? this.acceptedVpnDisclosureVersion,
      acceptedVpnDisclosureAtMs:
          acceptedVpnDisclosureAtMs ?? this.acceptedVpnDisclosureAtMs,
      detailedLoggingConsentAtMs: clearDetailedLoggingConsent
          ? null
          : (detailedLoggingConsentAtMs ?? this.detailedLoggingConsentAtMs),
    );
  }
}
