# SafeShield Architecture Documentation

## 1. Layered Clean Architecture

SafeShield separates **Presentation**, **Domain**, **Data**, and **Native Android Networking**:

1. **Presentation (`lib/presentation/`)**:
   - **Riverpod 3 (`AppController`)** holds immutable `AppState`, listens to `EventChannel` state/blocked-event streams, and dispatches rule reloads to Kotlin whenever categories, custom rules, Focus mode, DNS provider, or SafeSearch settings change.
   - **GoRouter (`StatefulShellRoute.indexedStack`)** preserves state across the 5 primary tabs (`Home`, `Filters`, `Activity`, `Focus`, `Settings`) and handles Android back navigation and notification deep links (`/blocked`).
   - **Material 3 Design System (`SafeShieldTheme`)**: Light & Dark palettes anchored on Deep Navy (`#0B1220`), Electric Blue (`#2563EB`), Emerald Green (`#10B981`), Soft White (`#F8FAFC`), Slate Grey (`#64748B`), and Warning Red (`#EF4444`), with reduced-motion and tabular-figure support.

2. **Domain (`lib/domain/models/`)**:
   - Strongly typed immutable models: `VpnStatus`, `VpnProtectionState`, `FilterCategoryState`, `CustomRule`, `FocusSchedule`, `ActiveFocusSession`, `AppSettings`, `AnalyticsSnapshot`, `BlocklistMetaSummary`.

3. **Data (`lib/data/`)**:
   - **`AppDatabase` (`sqflite`)**: Versioned SQLite database (`safeshield_app.db`, schema v2 with `onUpgrade` migration) storing user preferences, category selections, custom rules, Focus sessions/schedules, and false-positive reports.
   - **`VpnBridge` (`MethodChannel` / `EventChannel`)**: Typed bridge interface allowing full dependency injection in unit and widget tests.

4. **Native Android Engine (`android/app/src/main/kotlin/com/safeshield/safeshield/`)**:
   - **`SafeShieldVpnService`**: Foreground `VpnService` (`specialUse`) establishing a dual-stack IPv4/IPv6 TUN interface routing virtual DNS endpoints (`10.111.222.2/32`, `fd11:1111:1111::2/128`) only.
   - **`IpPacket` & `TcpDnsSessionManager`**: Bounds-checked IPv4/IPv6 + UDP/TCP parser and stateful RFC 1035 TCP DNS handler with IPv4/IPv6 pseudo-header checksums.
   - **`DnsPacket` & `DnsCache`**: RFC 1035 DNS parser (with compression pointer cycle guard), NXDOMAIN / `0.0.0.0` response builder, SafeSearch A/AAAA VIP rewriter, and bounded 2,048-entry TTL-aware LRU cache.
   - **`UpstreamDnsClient`**: Protected-socket (`vpnService.protect(socket)` + `network.bindSocket(socket)`) UDP DNS, TCP DNS, and RFC 8484 DNS-over-HTTPS (DoH) resolver.
   - **`CompactDomainIndex` & `DomainMatcher`**: Lock-free `AtomicReference<RuleSnapshot>` using a flat ASCII byte arena + open-addressed 64-bit hash table (~3-4 MB RAM for 250,000 domains) with deterministic precedence:
     1. Custom Allowlist (exact & subdomain)
     2. Custom Blocklist (exact & subdomain, respecting temporary expiry)
     3. Mozilla DoH canary (`use-application-dns.net`)
     4. Active Focus Mode (manual countdown or active `FocusSchedule`)
     5. Enabled Category Blocklists
   - **`NativeDatabase` & `BlocklistUpdater`**: Persists real daily category counters, VPN session durations, and optional opt-in detailed events even when the Flutter Activity is destroyed. Blocklist snapshots are stored gzipped with CRC32 verification and automatic backup rollback (`active_blocklist.bin.gz` / `backup_blocklist.bin.gz`).
   - **`BlocklistUpdateWorker`**: Android `WorkManager` `CoroutineWorker` for 24-hour background updates with `NetworkType` & battery constraints.
   - **`SecurityManager`**: `PBKDF2WithHmacSHA256` (120,000 iterations, 16-byte random salt) PIN hashing sealed via `AndroidKeyStore` AES-256-GCM, plus `BiometricPrompt`.

---

## 2. Data Flow Diagram

```
[App / Browser DNS Query]
        │
        ▼ (Routed to 10.111.222.2:53 or fd11:1111:1111::2:53 via TUN)
[SafeShieldVpnService] ──▶ [IpPacket + DnsPacket.parseQuery]
        │
        ▼
[DomainMatcher.evaluate(domain)]
   ├── Block ──▶ Record daily stats (+ optional event log)
   │             Emit VpnStateBus event ──▶ EventChannel ──▶ Flutter UI
   │             Return NXDOMAIN / 0.0.0.0 (TTL 5s)
   └── Allow ──▶ SafeSearch VIP rewrite? ──▶ DnsCache hit?
                        │                        │ (miss)
                        ▼                        ▼
                 [UpstreamDnsClient (protect() socket -> UDP/TCP/DoH)]
```
