class AppCatalogPreset {
  const AppCatalogPreset({
    required this.packageName,
    required this.appName,
    required this.categoryLabel,
    required this.domains,
  });

  final String packageName;
  final String appName;
  final String categoryLabel;
  final List<String> domains;
}

/// Verified package-to-domain catalog for popular Android apps.
/// Used for both Option 1 (DNS network shield) and quick-toggle discovery on-device.
abstract final class AppBlockCatalog {
  static const List<AppCatalogPreset> presets = [
    AppCatalogPreset(
      packageName: 'com.google.android.youtube',
      appName: 'YouTube',
      categoryLabel: 'Video',
      domains: [
        'youtube.com',
        'm.youtube.com',
        'youtu.be',
        'youtubei.googleapis.com',
        'ytimg.com',
        'googlevideo.com',
        'yt3.ggpht.com',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.google.android.apps.youtube.music',
      appName: 'YouTube Music',
      categoryLabel: 'Streaming',
      domains: ['music.youtube.com'],
    ),
    AppCatalogPreset(
      packageName: 'com.google.android.apps.youtube.kids',
      appName: 'YouTube Kids',
      categoryLabel: 'Video',
      domains: ['youtubekids.com'],
    ),
    AppCatalogPreset(
      packageName: 'com.instagram.android',
      appName: 'Instagram',
      categoryLabel: 'Social Media',
      domains: [
        'instagram.com',
        'i.instagram.com',
        'cdninstagram.com',
        'ig.me',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.zhiliaoapp.musically',
      appName: 'TikTok',
      categoryLabel: 'Video & Social',
      domains: [
        'tiktok.com',
        'tiktokv.com',
        'tiktokcdn.com',
        'musical.ly',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.ss.android.ugc.trill',
      appName: 'TikTok (Asia)',
      categoryLabel: 'Video & Social',
      domains: [
        'tiktok.com',
        'tiktokv.com',
        'tiktokcdn.com',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.facebook.katana',
      appName: 'Facebook',
      categoryLabel: 'Social Media',
      domains: [
        'facebook.com',
        'fb.com',
        'fbcdn.net',
        'fbsbx.com',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.facebook.lite',
      appName: 'Facebook Lite',
      categoryLabel: 'Social Media',
      domains: [
        'facebook.com',
        'fbcdn.net',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.snapchat.android',
      appName: 'Snapchat',
      categoryLabel: 'Social Media',
      domains: [
        'snapchat.com',
        'sc-cdn.net',
        'snap-dev.net',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.twitter.android',
      appName: 'X (Twitter)',
      categoryLabel: 'Social Media',
      domains: [
        'x.com',
        'twitter.com',
        'twimg.com',
        't.co',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.reddit.frontpage',
      appName: 'Reddit',
      categoryLabel: 'Social Media',
      domains: [
        'reddit.com',
        'redd.it',
        'redditmedia.com',
        'redditstatic.com',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.netflix.mediaclient',
      appName: 'Netflix',
      categoryLabel: 'Streaming',
      domains: [
        'netflix.com',
        'nflxvideo.net',
        'nflximg.net',
      ],
    ),
    AppCatalogPreset(
      packageName: 'tv.twitch.android.app',
      appName: 'Twitch',
      categoryLabel: 'Streaming',
      domains: [
        'twitch.tv',
        'ttvnw.net',
        'jtvnw.net',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.discord',
      appName: 'Discord',
      categoryLabel: 'Messaging',
      domains: [
        'discord.com',
        'discordapp.com',
        'discord.gg',
        'discord.media',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.whatsapp',
      appName: 'WhatsApp',
      categoryLabel: 'Messaging',
      domains: [
        'whatsapp.com',
        'whatsapp.net',
        'wa.me',
      ],
    ),
    AppCatalogPreset(
      packageName: 'org.telegram.messenger',
      appName: 'Telegram',
      categoryLabel: 'Messaging',
      domains: [
        'telegram.org',
        't.me',
        'tdesktop.com',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.spotify.music',
      appName: 'Spotify',
      categoryLabel: 'Streaming',
      domains: [
        'spotify.com',
        'scdn.co',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.roblox.client',
      appName: 'Roblox',
      categoryLabel: 'Gaming',
      domains: [
        'roblox.com',
        'rbxcdn.com',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.tencent.ig',
      appName: 'PUBG Mobile',
      categoryLabel: 'Gaming',
      domains: [
        'pubgmobile.com',
        'igamecj.com',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.pubg.imobile',
      appName: 'BGMI',
      categoryLabel: 'Gaming',
      domains: [
        'battlegroundsmobileindia.com',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.dts.freefireth',
      appName: 'Free Fire',
      categoryLabel: 'Gaming',
      domains: [
        'ff.garena.com',
        'garena.com',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.dts.freefiremax',
      appName: 'Free Fire MAX',
      categoryLabel: 'Gaming',
      domains: [
        'ff.garena.com',
        'garena.com',
      ],
    ),
    AppCatalogPreset(
      packageName: 'com.pinterest',
      appName: 'Pinterest',
      categoryLabel: 'Social Media',
      domains: [
        'pinterest.com',
        'pinimg.com',
      ],
    ),
  ];

  static final Map<String, AppCatalogPreset> byPackage = {
    for (final p in presets) p.packageName: p,
  };

  static List<String> domainsForPackage(String packageName) {
    return byPackage[packageName]?.domains ?? const [];
  }

  static String? categoryForPackage(String packageName) {
    return byPackage[packageName]?.categoryLabel;
  }
}
