class AppUpdateManifest {
  const AppUpdateManifest({
    required this.latestVersionCode,
    required this.latestVersionName,
    required this.apkUrl,
    required this.sha256,
    this.selectedAbi = 'universal',
    this.releaseNotes = '',
    this.mandatory = false,
    this.publishedAt = '',
  });

  final int latestVersionCode;
  final String latestVersionName;
  final String apkUrl;
  final String sha256;
  final String selectedAbi;
  final String releaseNotes;
  final bool mandatory;
  final String publishedAt;

  factory AppUpdateManifest.fromMap(Map<Object?, Object?> map) {
    return AppUpdateManifest(
      latestVersionCode: (map['latestVersionCode'] as num?)?.toInt() ?? 0,
      latestVersionName: (map['latestVersionName'] as String?) ?? '',
      apkUrl: (map['apkUrl'] as String?) ?? '',
      sha256: (map['sha256'] as String?) ?? '',
      selectedAbi: (map['selectedAbi'] as String?) ?? 'universal',
      releaseNotes: (map['releaseNotes'] as String?) ?? '',
      mandatory: (map['mandatory'] as bool?) ?? false,
      publishedAt: (map['publishedAt'] as String?) ?? '',
    );
  }
}

class AppUpdateCheckResult {
  const AppUpdateCheckResult({
    required this.success,
    required this.updateAvailable,
    required this.currentVersionCode,
    required this.currentVersionName,
    this.manifest,
    this.errorMessage,
  });

  final bool success;
  final bool updateAvailable;
  final int currentVersionCode;
  final String currentVersionName;
  final AppUpdateManifest? manifest;
  final String? errorMessage;

  factory AppUpdateCheckResult.fromMap(Map<Object?, Object?> map) {
    final manifestRaw = map['manifest'];
    return AppUpdateCheckResult(
      success: (map['success'] as bool?) ?? false,
      updateAvailable: (map['updateAvailable'] as bool?) ?? false,
      currentVersionCode: (map['currentVersionCode'] as num?)?.toInt() ?? 1,
      currentVersionName: (map['currentVersionName'] as String?) ?? '1.0.0',
      manifest: manifestRaw is Map<Object?, Object?>
          ? AppUpdateManifest.fromMap(manifestRaw)
          : null,
      errorMessage: map['errorMessage'] as String?,
    );
  }
}

class AppUpdateDownloadResult {
  const AppUpdateDownloadResult({
    required this.success,
    required this.needsInstallPermission,
    required this.installerLaunched,
    required this.message,
  });

  final bool success;
  final bool needsInstallPermission;
  final bool installerLaunched;
  final String message;

  factory AppUpdateDownloadResult.fromMap(Map<Object?, Object?> map) {
    return AppUpdateDownloadResult(
      success: (map['success'] as bool?) ?? false,
      needsInstallPermission: (map['needsInstallPermission'] as bool?) ?? false,
      installerLaunched: (map['installerLaunched'] as bool?) ?? false,
      message: (map['message'] as String?) ?? '',
    );
  }
}

class UpdateInstallSource {
  const UpdateInstallSource({
    this.installerPackage,
    this.isPlayStore = false,
    this.primaryAbi = 'arm64-v8a',
    this.savedManifestUrl = '',
    this.autoCheckEnabled = true,
    this.lastCheckedMs = 0,
    this.canRequestPackageInstalls = false,
  });

  final String? installerPackage;
  final bool isPlayStore;
  final String primaryAbi;
  final String savedManifestUrl;
  final bool autoCheckEnabled;
  final int lastCheckedMs;
  final bool canRequestPackageInstalls;

  factory UpdateInstallSource.fromMap(Map<Object?, Object?> map) {
    return UpdateInstallSource(
      installerPackage: map['installerPackage'] as String?,
      isPlayStore: (map['isPlayStore'] as bool?) ?? false,
      primaryAbi: (map['primaryAbi'] as String?) ?? 'arm64-v8a',
      savedManifestUrl: (map['savedManifestUrl'] as String?) ?? '',
      autoCheckEnabled: (map['autoCheckEnabled'] as bool?) ?? true,
      lastCheckedMs: (map['lastCheckedMs'] as num?)?.toInt() ?? 0,
      canRequestPackageInstalls:
          (map['canRequestPackageInstalls'] as bool?) ?? false,
    );
  }
}
