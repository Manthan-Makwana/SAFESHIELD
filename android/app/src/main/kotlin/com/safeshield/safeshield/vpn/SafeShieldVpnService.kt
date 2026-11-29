package com.safeshield.safeshield.vpn

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import android.telephony.TelephonyManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.safeshield.safeshield.MainActivity
import com.safeshield.safeshield.R
import com.safeshield.safeshield.data.NativeDatabase
import com.safeshield.safeshield.filter.DomainMatcher
import com.safeshield.safeshield.filter.DomainNormalizer
import com.safeshield.safeshield.filter.FilterDecision
import com.safeshield.safeshield.net.DnsCache
import com.safeshield.safeshield.net.DnsPacket
import com.safeshield.safeshield.net.DnsProviderProfile
import com.safeshield.safeshield.net.IpPacket
import com.safeshield.safeshield.net.TcpDnsSessionManager
import com.safeshield.safeshield.net.UpstreamDnsClient
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.InetAddress
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference

/**
 * Production Android VpnService implementing a local DNS-only VPN routing architecture.
 *
 * Routes virtual DNS server addresses (10.111.222.2/32 and fd11:1111:1111::2/128) through
 * the TUN interface while allowing normal TCP/UDP/QUIC traffic to flow directly over the physical
 * interface at full speed without root or remote VPN servers.
 */
class SafeShieldVpnService : VpnService() {

    private lateinit var nativeDb: NativeDatabase
    private val matcher = DomainMatcher()
    private val dnsCache = DnsCache(2048)
    private val tcpManager = TcpDnsSessionManager()
    private val safeSearchVipCache = ConcurrentHashMap<String, List<InetAddress>>()
    private val alertThrottle = ConcurrentHashMap<String, Long>()

    private val running = AtomicBoolean(false)
    private val underlyingNetworkRef = AtomicReference<Network?>(null)
    private val tunInterfaceRef = AtomicReference<ParcelFileDescriptor?>(null)
    private val tunWriteLock = Any()

    private var workerExecutor: ExecutorService? = null
    private var readerThread: Thread? = null
    private var connectivityManager: ConnectivityManager? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    @Volatile
    private var sessionStartedAtMs: Long = 0L
    @Volatile
    private var currentNetworkLabel: String = "Unknown"
    @Volatile
    private var lastDnsProfileId: String = "cloudflare_family"

    private val upstreamClient by lazy {
        UpstreamDnsClient(this) { underlyingNetworkRef.get() }
    }

    override fun onCreate() {
        super.onCreate()
        nativeDb = NativeDatabase(applicationContext)
        connectivityManager = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        createNotificationChannels()
        refreshNetworkMetadata()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopVpn(reason = null)
                return START_NOT_STICKY
            }

            ACTION_RELOAD_RULES -> {
                reloadRulesFromDb()
                return START_STICKY
            }

            ACTION_START, ACTION_ALWAYS_ON, null -> {
                startVpn()
                return START_STICKY
            }

            else -> {
                startVpn()
                return START_STICKY
            }
        }
    }

    override fun onRevoke() {
        stopVpn(
            errorCode = "vpn_revoked",
            reason = "VPN permission was revoked or another VPN app became active."
        )
        super.onRevoke()
    }

    override fun onDestroy() {
        stopVpn(reason = null)
        super.onDestroy()
    }

    @Synchronized
    private fun startVpn() {
        if (running.get()) {
            reloadRulesFromDb()
            return
        }

        if (prepare(this) != null) {
            VpnStateBus.updateState {
                it.copy(
                    state = VpnState.PERMISSION_REQUIRED,
                    sessionStartedAtMs = null,
                    errorCode = "permission_required",
                    errorMessage = "VPN permission is required before starting protection."
                )
            }
            stopSelf()
            return
        }

        sessionStartedAtMs = System.currentTimeMillis()
        VpnStateBus.updateState {
            it.copy(
                state = VpnState.CONNECTING,
                sessionStartedAtMs = sessionStartedAtMs,
                todayBlockedCount = nativeDb.getTodayBlockedTotal(),
                errorCode = null,
                errorMessage = null
            )
        }

        startForegroundNotification()
        registerNetworkCallback()
        reloadRulesFromDb()

        val pfd = try {
            establishTun()
        } catch (e: Exception) {
            VpnStateBus.updateState {
                it.copy(
                    state = VpnState.ERROR,
                    sessionStartedAtMs = null,
                    errorCode = "tun_establish_failed",
                    errorMessage = e.message ?: "Failed to initialize local VPN TUN interface."
                )
            }
            stopForegroundCompat()
            stopSelf()
            return
        }

        if (pfd == null) {
            VpnStateBus.updateState {
                it.copy(
                    state = VpnState.ERROR,
                    sessionStartedAtMs = null,
                    errorCode = "tun_null",
                    errorMessage = "Android could not establish the VPN interface. Another VPN may be active."
                )
            }
            stopForegroundCompat()
            stopSelf()
            return
        }

        tunInterfaceRef.set(pfd)
        running.set(true)
        workerExecutor = Executors.newFixedThreadPool(6)
        readerThread = Thread({ runTunLoop(pfd) }, "SafeShield-TunReader").apply {
            priority = Thread.NORM_PRIORITY + 1
            start()
        }

        refreshNetworkMetadata()
        VpnStateBus.updateState {
            it.copy(
                state = VpnState.PROTECTED,
                sessionStartedAtMs = sessionStartedAtMs,
                networkType = currentNetworkLabel,
                todayBlockedCount = nativeDb.getTodayBlockedTotal(),
                errorCode = null,
                errorMessage = null
            )
        }
        updateNotification()
    }

    private fun establishTun(): ParcelFileDescriptor? {
        val configureIntent = PendingIntent.getActivity(
            this,
            100,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = Builder()
            .setSession("SafeShield Protection")
            .setMtu(1500)
            .setBlocking(true)
            .setConfigureIntent(configureIntent)
            // IPv4 virtual interface & local DNS sink
            .addAddress(TUN_IPV4_ADDR, 32)
            .addDnsServer(TUN_IPV4_DNS)
            .addRoute(TUN_IPV4_DNS, 32)
            // IPv6 virtual interface & local DNS sink
            .addAddress(TUN_IPV6_ADDR, 128)
            .addDnsServer(TUN_IPV6_DNS)
            .addRoute(TUN_IPV6_DNS, 128)

        runCatching { builder.addDisallowedApplication(packageName) }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            builder.setMetered(false)
        }

        return builder.establish()
    }

    private fun runTunLoop(pfd: ParcelFileDescriptor) {
        val input = FileInputStream(pfd.fileDescriptor)
        val output = FileOutputStream(pfd.fileDescriptor)
        val buffer = ByteArray(32768)

        try {
            while (running.get()) {
                val readLen = input.read(buffer)
                if (readLen < 0) break
                if (readLen == 0) continue

                val packetCopy = buffer.copyOf(readLen)
                val parsed = IpPacket.parse(packetCopy, readLen) ?: continue

                when (parsed) {
                    is IpPacket.TransportPacket.Udp -> {
                        if (parsed.dstPort == 53) {
                            workerExecutor?.execute {
                                handleUdpDns(parsed, output)
                            }
                        }
                    }

                    is IpPacket.TransportPacket.Tcp -> {
                        if (parsed.dstPort == 53) {
                            workerExecutor?.execute {
                                handleTcpDns(parsed, output)
                            }
                        }
                    }
                }
            }
        } catch (_: Exception) {
            // Expected when ParcelFileDescriptor is closed on stopVpn()
        } finally {
            if (running.get()) {
                stopVpn(
                    errorCode = "tun_loop_terminated",
                    reason = "VPN packet loop terminated unexpectedly."
                )
            }
        }
    }

    private fun handleUdpDns(pkt: IpPacket.TransportPacket.Udp, output: FileOutputStream) {
        val responseDns = processDnsPayload(pkt.payload, preferTcp = false) ?: return
        val ipResponse = IpPacket.buildUdpResponse(
            ipVersion = pkt.ipVersion,
            srcIp = pkt.dstIp,
            dstIp = pkt.srcIp,
            srcPort = pkt.dstPort,
            dstPort = pkt.srcPort,
            payload = responseDns
        )
        writeTunPacket(output, ipResponse)
    }

    private fun handleTcpDns(pkt: IpPacket.TransportPacket.Tcp, output: FileOutputStream) {
        val responses = tcpManager.handlePacket(pkt) { dnsBytes ->
            processDnsPayload(dnsBytes, preferTcp = true) ?: dnsBytes
        }
        for (ipResponse in responses) {
            writeTunPacket(output, ipResponse)
        }
    }

    private fun writeTunPacket(output: FileOutputStream, packet: ByteArray) {
        synchronized(tunWriteLock) {
            if (!running.get()) return
            runCatching { output.write(packet) }
        }
    }

    private fun processDnsPayload(dnsBytes: ByteArray, preferTcp: Boolean): ByteArray? {
        val query = DnsPacket.parseQuery(dnsBytes) ?: return null
        val normalized = DomainNormalizer.normalize(query.questionName)
        val profile = DnsProviderProfile.fromId(
            id = nativeDb.getDnsProviderId(),
            useDoh = nativeDb.useDoh(),
            customPrimary = nativeDb.getCustomDnsPrimary(),
            customSecondary = nativeDb.getCustomDnsSecondary()
        )

        if (normalized != null) {
            when (val decision = matcher.evaluate(normalized)) {
                is FilterDecision.Block -> {
                    // Don't inflate user-facing block statistics for Mozilla's DoH canary probe
                    if (decision.categoryId != "doh_canary") {
                        val detailed = nativeDb.isDetailedLoggingEnabled()
                        nativeDb.recordBlockedEvent(
                            domain = normalized,
                            categoryId = decision.categoryId,
                            reason = decision.reason.name,
                            detailedLoggingEnabled = detailed
                        )
                        val todayTotal = nativeDb.getTodayBlockedTotal()
                        VpnStateBus.emitBlockedEvent(
                            domain = normalized,
                            categoryId = decision.categoryId,
                            reason = decision.reason.name,
                            todayTotal = todayTotal
                        )
                        if (query.qType == DnsPacket.TYPE_A) {
                            updateNotification()
                            maybeShowBlockedNotification(normalized, decision.categoryId)
                        }
                    }
                    return DnsPacket.buildBlockedResponse(
                        query = query,
                        useNxDomain = nativeDb.useNxDomainResponse()
                    )
                }

                is FilterDecision.Allow -> {
                    val safeSearchTarget = matcher.safeSearchTarget(normalized)
                    if (safeSearchTarget != null &&
                        (query.qType == DnsPacket.TYPE_A || query.qType == DnsPacket.TYPE_AAAA)
                    ) {
                        resolveSafeSearchResponse(query, safeSearchTarget, profile)?.let {
                            return it
                        }
                    }
                }

                is FilterDecision.AllowByAllowlist -> {
                    // Explicitly allowlisted by user: skip SafeSearch rewrite and resolve normally
                }
            }

            dnsCache.get(normalized, query.qType, profile.cacheKey, query.transactionId)?.let { cached ->
                return cached
            }
        }

        return try {
            val upstreamResp = upstreamClient.query(dnsBytes, profile, preferTcp = preferTcp)
            if (normalized != null) {
                val ttl = DnsPacket.extractMinTtlSeconds(upstreamResp)
                dnsCache.put(normalized, query.qType, profile.cacheKey, upstreamResp, ttl)
            }
            upstreamResp
        } catch (_: Exception) {
            DnsPacket.buildServFailResponse(query)
        }
    }

    private fun resolveSafeSearchResponse(
        query: DnsPacket.ParsedQuery,
        targetCname: String,
        profile: DnsProviderProfile
    ): ByteArray? {
        val cacheKey = "$targetCname:${query.qType}"
        val cachedAddrs = safeSearchVipCache[cacheKey]
        if (!cachedAddrs.isNullOrEmpty()) {
            return DnsPacket.buildAddressResponse(query, cachedAddrs)
        }
        return try {
            val req = DnsPacket.buildQuery(targetCname, query.qType)
            val resp = upstreamClient.query(req, profile)
            val addrs = DnsPacket.extractAddresses(resp)
            if (addrs.isNotEmpty()) {
                safeSearchVipCache[cacheKey] = addrs
                DnsPacket.buildAddressResponse(query, addrs)
            } else {
                null
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun reloadRulesFromDb() {
        val newProfileId = nativeDb.getDnsProviderId()
        val snapshot = nativeDb.loadRuleSnapshot()
        matcher.updateSnapshot(snapshot)
        dnsCache.clear()
        safeSearchVipCache.clear()
        if (newProfileId != lastDnsProfileId) {
            lastDnsProfileId = newProfileId
        }
        updateNotification()
    }

    @Synchronized
    private fun stopVpn(errorCode: String? = null, reason: String? = null) {
        val wasRunning = running.getAndSet(false)
        if (wasRunning || tunInterfaceRef.get() != null) {
            VpnStateBus.updateState {
                it.copy(state = VpnState.DISCONNECTING)
            }
        }

        unregisterNetworkCallback()
        tcpManager.clear()
        dnsCache.clear()
        safeSearchVipCache.clear()

        runCatching { tunInterfaceRef.getAndSet(null)?.close() }
        runCatching { readerThread?.interrupt() }
        readerThread = null
        runCatching { workerExecutor?.shutdownNow() }
        workerExecutor = null

        if (sessionStartedAtMs > 0L) {
            nativeDb.recordVpnSession(
                startedAtMs = sessionStartedAtMs,
                endedAtMs = System.currentTimeMillis(),
                networkType = currentNetworkLabel
            )
            sessionStartedAtMs = 0L
        }

        stopForegroundCompat()
        VpnStateBus.updateState {
            it.copy(
                state = if (errorCode != null) VpnState.ERROR else VpnState.DISCONNECTED,
                sessionStartedAtMs = null,
                todayBlockedCount = nativeDb.getTodayBlockedTotal(),
                errorCode = errorCode,
                errorMessage = reason
            )
        }
        stopSelf()
    }

    private fun registerNetworkCallback() {
        val cm = connectivityManager ?: return
        if (networkCallback != null) return

        val request = NetworkRequest.Builder()
            .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            .addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
            .build()

        val cb = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                underlyingNetworkRef.set(network)
                dnsCache.clear()
                refreshNetworkMetadata()
                if (running.get()) {
                    VpnStateBus.updateState {
                        it.copy(
                            state = VpnState.PROTECTED,
                            networkType = currentNetworkLabel,
                            errorCode = null,
                            errorMessage = null
                        )
                    }
                    updateNotification()
                }
            }

            override fun onCapabilitiesChanged(network: Network, networkCapabilities: NetworkCapabilities) {
                underlyingNetworkRef.set(network)
                refreshNetworkMetadata()
            }

            override fun onLinkPropertiesChanged(network: Network, linkProperties: LinkProperties) {
                underlyingNetworkRef.set(network)
                refreshNetworkMetadata(linkProperties)
            }

            override fun onLost(network: Network) {
                if (underlyingNetworkRef.get() == network) {
                    underlyingNetworkRef.set(null)
                }
                refreshNetworkMetadata()
                if (running.get() && currentNetworkLabel == "Offline") {
                    VpnStateBus.updateState {
                        it.copy(
                            state = VpnState.RECONNECTING,
                            networkType = "Offline",
                            errorCode = "no_internet",
                            errorMessage = "No active internet connection detected. Waiting to reconnect."
                        )
                    }
                    updateNotification()
                }
            }
        }

        networkCallback = cb
        runCatching { cm.registerNetworkCallback(request, cb) }
    }

    private fun unregisterNetworkCallback() {
        val cm = connectivityManager ?: return
        networkCallback?.let { cb ->
            runCatching { cm.unregisterNetworkCallback(cb) }
        }
        networkCallback = null
        underlyingNetworkRef.set(null)
    }

    private fun refreshNetworkMetadata(explicitProps: LinkProperties? = null) {
        val status = inspectCurrentNetwork(
            this,
            connectivityManager,
            explicitProps,
            preferredNetwork = underlyingNetworkRef.get()
        )
        currentNetworkLabel = status.networkType
        VpnStateBus.updateState {
            it.copy(
                networkType = status.networkType,
                privateDnsActive = status.privateDnsActive,
                privateDnsHost = status.privateDnsHost
            )
        }
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val protectionChannel = NotificationChannel(
                CHANNEL_PROTECTION,
                "SafeShield Protection Status",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Persistent status notification while SafeShield local VPN protection is active."
                setShowBadge(false)
            }
            val alertsChannel = NotificationChannel(
                CHANNEL_ALERTS,
                "Blocked Website Alerts",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Optional alerts when SafeShield blocks a website."
            }
            nm.createNotificationChannel(protectionChannel)
            nm.createNotificationChannel(alertsChannel)
        }
    }

    private fun buildProtectionNotification(): Notification {
        val openIntent = PendingIntent.getActivity(
            this,
            1,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopIntent = PendingIntent.getService(
            this,
            2,
            Intent(this, SafeShieldVpnService::class.java).apply { action = ACTION_STOP },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val blockedToday = nativeDb.getTodayBlockedTotal()
        val snap = VpnStateBus.currentState()
        val title = when (snap.state) {
            VpnState.RECONNECTING -> "SafeShield Reconnecting • $currentNetworkLabel"
            else -> "SafeShield Protected • $currentNetworkLabel"
        }
        val subtitle = if (blockedToday == 1L) {
            "1 request blocked today"
        } else {
            "$blockedToday requests blocked today"
        }

        val builder = NotificationCompat.Builder(this, CHANNEL_PROTECTION)
            .setSmallIcon(R.drawable.ic_shield_notification)
            .setContentTitle(title)
            .setContentText(subtitle)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setContentIntent(openIntent)
            .addAction(0, "Pause", stopIntent)

        if (sessionStartedAtMs > 0L) {
            builder.setWhen(sessionStartedAtMs)
            builder.setShowWhen(true)
            builder.setUsesChronometer(true)
        }
        return builder.build()
    }

    private fun startForegroundNotification() {
        val notification = buildProtectionNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID_PROTECTION,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID_PROTECTION, notification)
        }
    }

    private fun updateNotification() {
        if (!running.get()) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(NOTIFICATION_ID_PROTECTION, buildProtectionNotification())
    }

    private fun stopForegroundCompat() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    private fun maybeShowBlockedNotification(domain: String, categoryId: String) {
        if (!nativeDb.isBlockedAlertsEnabled()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return
        }

        val now = System.currentTimeMillis()
        val last = alertThrottle[domain] ?: 0L
        if (now - last < 15_000L) return
        alertThrottle[domain] = now

        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(MainActivity.EXTRA_BLOCKED_DOMAIN, domain)
            putExtra(MainActivity.EXTRA_BLOCKED_CATEGORY, categoryId)
        }
        val pi = PendingIntent.getActivity(
            this,
            domain.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(this, CHANNEL_ALERTS)
            .setSmallIcon(R.drawable.ic_shield_notification)
            .setContentTitle("Blocked $domain")
            .setContentText("Category: ${categoryDisplayName(categoryId)}. Tap for details or review.")
            .setAutoCancel(true)
            .setContentIntent(pi)
            .build()

        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(2000 + (domain.hashCode() and 0x3FF), notification)
    }

    private fun categoryDisplayName(id: String): String = when (id) {
        "adult_porn" -> "Adult & Pornography"
        "explicit_content" -> "Explicit Content"
        "adult_ads" -> "Adult Advertisements"
        "gambling" -> "Gambling & Betting"
        "malware" -> "Malicious Websites"
        "phishing" -> "Phishing Websites"
        "scams" -> "Scam Websites"
        "piracy" -> "Pirated Streaming"
        "harmful_downloads" -> "Harmful Downloads"
        "social_media" -> "Social Media"
        "gaming" -> "Online Gaming"
        "dating" -> "Dating Websites"
        "ads" -> "Advertisement Networks"
        "trackers" -> "Trackers"
        "distractions" -> "Distracting Websites"
        "focus_distractions" -> "Focus Mode"
        "custom_blocklist" -> "Custom Blocklist"
        "app_blocker" -> "App Blocker"
        else -> id
    }

    data class NetworkInspection(
        val networkType: String,
        val privateDnsActive: Boolean,
        val privateDnsHost: String?
    )

    companion object {
        const val ACTION_START = "com.safeshield.safeshield.ACTION_START"
        const val ACTION_STOP = "com.safeshield.safeshield.ACTION_STOP"
        const val ACTION_RELOAD_RULES = "com.safeshield.safeshield.ACTION_RELOAD_RULES"
        const val ACTION_ALWAYS_ON = "android.net.VpnService"

        private const val CHANNEL_PROTECTION = "safeshield_protection"
        private const val CHANNEL_ALERTS = "safeshield_alerts"
        private const val NOTIFICATION_ID_PROTECTION = 1001

        private const val TUN_IPV4_ADDR = "10.111.222.1"
        private const val TUN_IPV4_DNS = "10.111.222.2"
        private const val TUN_IPV6_ADDR = "fd11:1111:1111::1"
        private const val TUN_IPV6_DNS = "fd11:1111:1111::2"

        fun inspectCurrentNetwork(
            context: Context,
            cm: ConnectivityManager?,
            explicitProps: LinkProperties? = null,
            preferredNetwork: Network? = null
        ): NetworkInspection {
            if (cm == null) return NetworkInspection("Unknown", false, null)
            val targetNetwork = preferredNetwork ?: cm.activeNetwork

            if (targetNetwork == null) {
                return NetworkInspection("Offline", false, null)
            }

            val caps = cm.getNetworkCapabilities(targetNetwork)
            val linkProps = explicitProps ?: cm.getLinkProperties(targetNetwork)

            val label = when {
                caps == null -> "Offline"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "Wi-Fi"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "Ethernet"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> detectCellularGeneration(context)
                else -> "Connected"
            }

            var privateDnsActive = false
            var privateDnsHost: String? = null
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && linkProps != null) {
                privateDnsActive = linkProps.isPrivateDnsActive
                privateDnsHost = linkProps.privateDnsServerName
            }
            return NetworkInspection(label, privateDnsActive, privateDnsHost)
        }

        private fun detectCellularGeneration(context: Context): String {
            return try {
                if (ContextCompat.checkSelfPermission(context, Manifest.permission.READ_PHONE_STATE) ==
                    PackageManager.PERMISSION_GRANTED
                ) {
                    val tm = context.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
                    @Suppress("DEPRECATION")
                    val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) tm.dataNetworkType else tm.networkType
                    when (type) {
                        TelephonyManager.NETWORK_TYPE_NR -> "Mobile 5G"
                        TelephonyManager.NETWORK_TYPE_LTE -> "Mobile 4G"
                        else -> "Mobile Data"
                    }
                } else {
                    "Mobile Data"
                }
            } catch (_: Exception) {
                "Mobile Data"
            }
        }
    }
}
