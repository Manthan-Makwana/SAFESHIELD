class DnsProviderOption {
  const DnsProviderOption({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.primaryAddress,
    required this.secondaryAddress,
    required this.supportsDoh,
    required this.isFamilySafe,
  });

  final String id;
  final String name;
  final String subtitle;
  final String primaryAddress;
  final String secondaryAddress;
  final bool supportsDoh;
  final bool isFamilySafe;
}

abstract final class DnsProviders {
  static const List<DnsProviderOption> all = [
    DnsProviderOption(
      id: 'cloudflare_family',
      name: 'Cloudflare Family DNS',
      subtitle: 'Blocks malware & adult domains upstream with low latency',
      primaryAddress: '1.1.1.3',
      secondaryAddress: '1.0.0.3',
      supportsDoh: true,
      isFamilySafe: true,
    ),
    DnsProviderOption(
      id: 'cleanbrowsing_family',
      name: 'CleanBrowsing Family Filter',
      subtitle: 'Blocks adult content, proxies & enforces strict search upstream',
      primaryAddress: '185.228.168.168',
      secondaryAddress: '185.228.169.168',
      supportsDoh: true,
      isFamilySafe: true,
    ),
    DnsProviderOption(
      id: 'adguard_family',
      name: 'AdGuard Family DNS',
      subtitle: 'Blocks adult sites, ads, trackers & phishing upstream',
      primaryAddress: '94.140.14.15',
      secondaryAddress: '94.140.15.16',
      supportsDoh: true,
      isFamilySafe: true,
    ),
    DnsProviderOption(
      id: 'cloudflare_standard',
      name: 'Cloudflare Standard DNS',
      subtitle: 'Fast neutral upstream; relies purely on SafeShield local rules',
      primaryAddress: '1.1.1.1',
      secondaryAddress: '1.0.0.1',
      supportsDoh: true,
      isFamilySafe: false,
    ),
    DnsProviderOption(
      id: 'quad9',
      name: 'Quad9 Security DNS',
      subtitle: 'Blocks malicious & phishing threats without content filtering',
      primaryAddress: '9.9.9.9',
      secondaryAddress: '149.112.112.112',
      supportsDoh: true,
      isFamilySafe: false,
    ),
    DnsProviderOption(
      id: 'custom',
      name: 'Custom DNS Server',
      subtitle: 'Specify your own IPv4 or IPv6 DNS resolver',
      primaryAddress: 'Custom',
      secondaryAddress: 'Custom',
      supportsDoh: false,
      isFamilySafe: false,
    ),
  ];

  static DnsProviderOption byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return all.first;
  }
}
