/// Centralized legal metadata, placeholders, policy versions, and canonical URL paths
/// for both the SafeShield Android application and ready-to-deploy static legal web pages.
///
/// IMPORTANT: Placeholder fields marked with `[...]` MUST be replaced with verified
/// developer/company details and reviewed by qualified legal counsel prior to public release.
abstract final class LegalConfig {
  static const String appName = 'SafeShield';
  static const String applicationId = 'com.safeshield.safeshield';
  static const String tagline = 'A safer internet starts here.';

  // Developer / Business Identity (Placeholders pending developer confirmation)
  static const String developerName =
      '[DEVELOPER_NAME — Placeholder Pending Developer Confirmation]';
  static const String legalEntityName =
      '[LEGAL_ENTITY_NAME — Placeholder Pending Developer Confirmation]';
  static const String officialWebsite =
      '[OFFICIAL_WEBSITE_URL — e.g., https://safeshield.example.com]';
  static const String registeredAddress =
      '[REGISTERED_ADDRESS — Placeholder Pending Developer Confirmation]';
  static const String governingJurisdiction =
      '[GOVERNING_LAW_AND_JURISDICTION — e.g., Laws of India / Courts of Bengaluru, Karnataka]';

  // Contacts (Placeholders pending developer confirmation)
  static const String supportEmail =
      '[SUPPORT_EMAIL — Placeholder Pending Developer Confirmation]';
  static const String privacyEmail =
      '[PRIVACY_EMAIL — Placeholder Pending Developer Confirmation]';
  static const String securityEmail =
      '[SECURITY_EMAIL — Placeholder Pending Developer Confirmation]';
  static const String grievanceOfficerName =
      '[GRIEVANCE_OFFICER_NAME — Placeholder Pending Developer Confirmation]';
  static const String grievanceEmail =
      '[GRIEVANCE_EMAIL — Placeholder Pending Developer Confirmation]';

  // Policy Dates & Versions
  static const String effectiveDate = 'November 29, 2026';
  static const String lastUpdatedDate = 'November 29, 2026';
  static const String privacyPolicyVersion = '2.2';
  static const String termsVersion = '2.1';
  static const String vpnDisclosureVersion = '2.1';
  static const String acceptableUseVersion = '2.1';
  static const String disclaimerVersion = '2.1';
  static const String dataRetentionVersion = '2.1';
  static const String childrensPrivacyVersion = '2.1';
  static const String thirdPartyVersion = '2.1';
  static const String securityPolicyVersion = '2.1';

  // Canonical Website Legal Paths
  static const String pathLegalHub = '/legal';
  static const String pathPrivacy = '/privacy-policy';
  static const String pathTerms = '/terms-and-conditions';
  static const String pathVpnDisclosure = '/vpn-disclosure';
  static const String pathAcceptableUse = '/acceptable-use';
  static const String pathDisclaimer = '/disclaimer';
  static const String pathDataRetention = '/data-retention';
  static const String pathChildrensPrivacy = '/childrens-privacy';
  static const String pathThirdParty = '/third-party-services';
  static const String pathSecurity = '/security-policy';
  static const String pathLicenses = '/licenses';
}
