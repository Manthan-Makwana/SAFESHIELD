import 'package:flutter/material.dart';

enum CategoryGroup { defaultProtection, optional }

class CategoryDefinition {
  const CategoryDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.group,
    required this.defaultEnabled,
    this.caveat,
  });

  final String id;
  final String name;
  final String description;
  final IconData icon;
  final CategoryGroup group;
  final bool defaultEnabled;
  final String? caveat;
}

abstract final class CategoryCatalog {
  static const List<CategoryDefinition> all = [
    // Default protection categories
    CategoryDefinition(
      id: 'adult_porn',
      name: 'Adult & Pornography',
      description: 'Blocks known adult and pornographic websites at DNS resolution.',
      icon: Icons.shield_outlined,
      group: CategoryGroup.defaultProtection,
      defaultEnabled: true,
      caveat: 'Blocks entire domains; cannot inspect encrypted media inside general social apps.',
    ),
    CategoryDefinition(
      id: 'explicit_content',
      name: 'Explicit Content',
      description: 'Filters sexually explicit communities, galleries, and NSFW portals.',
      icon: Icons.visibility_off_outlined,
      group: CategoryGroup.defaultProtection,
      defaultEnabled: true,
    ),
    CategoryDefinition(
      id: 'adult_ads',
      name: 'Adult Advertisements',
      description: 'Blocks adult-oriented ad networks, pop-unders, and redirect brokers.',
      icon: Icons.block_outlined,
      group: CategoryGroup.defaultProtection,
      defaultEnabled: true,
    ),
    CategoryDefinition(
      id: 'gambling',
      name: 'Gambling & Betting',
      description: 'Blocks online casinos, sportsbooks, and real-money betting platforms.',
      icon: Icons.casino_outlined,
      group: CategoryGroup.defaultProtection,
      defaultEnabled: true,
    ),
    CategoryDefinition(
      id: 'malware',
      name: 'Malicious Websites',
      description: 'Blocks domains known to distribute malware, spyware, or exploit kits.',
      icon: Icons.bug_report_outlined,
      group: CategoryGroup.defaultProtection,
      defaultEnabled: true,
    ),
    CategoryDefinition(
      id: 'phishing',
      name: 'Phishing Websites',
      description: 'Blocks deceptive credential-harvesting and fake login domains.',
      icon: Icons.phishing_outlined,
      group: CategoryGroup.defaultProtection,
      defaultEnabled: true,
    ),
    CategoryDefinition(
      id: 'scams',
      name: 'Scam Websites',
      description: 'Blocks fraudulent prize, tech-support, and crypto scam domains.',
      icon: Icons.gpp_maybe_outlined,
      group: CategoryGroup.defaultProtection,
      defaultEnabled: true,
    ),
    CategoryDefinition(
      id: 'piracy',
      name: 'Pirated Streaming',
      description: 'Blocks illicit torrent/piracy streaming portals while keeping legitimate streaming intact.',
      icon: Icons.copyright_outlined,
      group: CategoryGroup.defaultProtection,
      defaultEnabled: true,
    ),
    CategoryDefinition(
      id: 'harmful_downloads',
      name: 'Harmful Downloads',
      description: 'Blocks shady APK repackagers and deceptive software download mirrors.',
      icon: Icons.file_download_off_outlined,
      group: CategoryGroup.defaultProtection,
      defaultEnabled: true,
    ),

    // Optional categories
    CategoryDefinition(
      id: 'social_media',
      name: 'Social Media',
      description: 'Restricts major social platforms and short-video networks.',
      icon: Icons.groups_outlined,
      group: CategoryGroup.optional,
      defaultEnabled: false,
    ),
    CategoryDefinition(
      id: 'gaming',
      name: 'Online Gaming',
      description: 'Blocks browser game portals and major gaming storefronts.',
      icon: Icons.sports_esports_outlined,
      group: CategoryGroup.optional,
      defaultEnabled: false,
    ),
    CategoryDefinition(
      id: 'dating',
      name: 'Dating Websites',
      description: 'Blocks online dating platforms and matchmaking services.',
      icon: Icons.favorite_border_outlined,
      group: CategoryGroup.optional,
      defaultEnabled: false,
    ),
    CategoryDefinition(
      id: 'ads',
      name: 'Advertisement Networks',
      description: 'Blocks third-party ad servers and promotional banners across browsers and apps.',
      icon: Icons.ads_click_outlined,
      group: CategoryGroup.optional,
      defaultEnabled: false,
    ),
    CategoryDefinition(
      id: 'trackers',
      name: 'Trackers & Telemetry',
      description: 'Blocks behavioral analytics, fingerprinting scripts, and telemetry beacons.',
      icon: Icons.track_changes_outlined,
      group: CategoryGroup.optional,
      defaultEnabled: false,
    ),
    CategoryDefinition(
      id: 'distractions',
      name: 'Distracting Websites',
      description: 'Blocks viral meme aggregators and time-sink entertainment portals.',
      icon: Icons.hourglass_disabled_outlined,
      group: CategoryGroup.optional,
      defaultEnabled: false,
    ),
  ];

  static CategoryDefinition? byId(String id) {
    for (final cat in all) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  static String displayNameFor(String id) {
    switch (id) {
      case 'custom_blocklist':
        return 'Custom Blocklist';
      case 'focus_distractions':
        return 'Focus Mode';
      default:
        return byId(id)?.name ?? id;
    }
  }
}
