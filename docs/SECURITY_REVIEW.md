# SafeShield Security Review Report

## 1. Cryptographic & Key Storage Review
- **PIN Storage (`SecurityManager.kt`):**
  - Uses `PBKDF2WithHmacSHA256` with 120,000 iterations and a fresh 16-byte `SecureRandom` salt per PIN.
  - Compares derived hashes using `MessageDigest.isEqual` (constant-time equality).
  - Seals the derived hash and optional trusted-contact hint using `AndroidKeyStore` (`AES/GCM/NoPadding`, 256-bit key, random IV per encryption).
  - Plaintext PINs are never persisted or logged.
- **Backup Hardening (`AndroidManifest.xml`):**
  - `android:allowBackup="false"` and `android:fullBackupContent="false"` prevent ADB/cloud backup extraction of local databases and security preferences.

## 2. Network & Packet Parsing Hardening
- **Cleartext Disabled:** `res/xml/network_security_config.xml` sets `cleartextTrafficPermitted="false"`. `BlocklistUpdater` also rejects non-HTTPS URLs.
- **Routing Loop Prevention:** `UpstreamDnsClient` calls `VpnService.protect(socket)` (and binds to active physical `Network`) on every UDP, TCP, and DoH socket. Additionally, `SafeShieldVpnService` calls `addDisallowedApplication(packageName)`.
- **Malformed Packet Resilience:**
  - `IpPacket.parse` validates IPv4 IHL (`>= 20`), total lengths, IPv6 extension header counts (`max 6`), and transport header lengths before array slicing.
  - `DnsPacket.parseQuery` enforces header size (`>= 12`), label bounds, and a compression-pointer jump cap (`16`) to prevent infinite loops on adversarial DNS packets.
- **No Root Certificates / No HTTPS Decryption:** Confirmed absent across the entire codebase.

## 3. Input Validation & Database Integrity
- **Domain Sanitization:** Both `DomainNormalizer.kt` and `DomainValidator.dart` strip schemes/paths/ports, enforce RFC label lengths (`1..63`, total `<= 253`), convert IDNs via `IDN.toASCII`, and reject raw IPs/whitespace/invalid hostnames.
- **Atomic Blocklist Updates:** `NativeDatabase.writeBlocklistSnapshotAtomically` stages gzipped snapshots with a trailing CRC32 checksum, verifies readability before swapping, and retains `backup_blocklist.bin.gz` for automatic rollback if the active snapshot is ever corrupted.

## 4. Physical Device Testing Matrix (Required Verification Before Store Release)
Because this development environment has no physical Android handset attached (`adb devices` returned 0 devices), the following hardware-dependent checks must be executed on a physical Android device before release:
1. Wi-Fi & 4G/5G cellular filtering across Chrome, Chrome Incognito, Firefox, Edge, and messaging in-app links.
2. Wi-Fi ↔ 4G/5G handoff recovery and Offline → Online reconnection.
3. Screen lock, battery saver mode, and Flutter Activity swipe-away while VPN foreground service remains active.
4. Always-on VPN behavior across device reboot and VPN conflict (`onRevoke()`) when starting another VPN app.
5. Real-world memory & battery profiling with 200k+ loaded blocklist domains.
