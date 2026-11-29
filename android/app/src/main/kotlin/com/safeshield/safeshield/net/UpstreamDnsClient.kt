package com.safeshield.safeshield.net

import android.net.Network
import android.net.VpnService
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.IOException
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Socket
import java.net.URL
import javax.net.SocketFactory
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLSocketFactory

data class DnsProviderProfile(
    val id: String,
    val primaryIp: String,
    val secondaryIp: String,
    val dohUrl: String?,
    val useDoh: Boolean
) {
    val cacheKey: String get() = "$id:${if (useDoh && dohUrl != null) "doh" else primaryIp}"

    companion object {
        fun fromId(id: String, useDoh: Boolean, customPrimary: String?, customSecondary: String?): DnsProviderProfile {
            return when (id) {
                "cloudflare_family" -> DnsProviderProfile(
                    id = id,
                    primaryIp = "1.1.1.3",
                    secondaryIp = "1.0.0.3",
                    dohUrl = "https://family.cloudflare-dns.com/dns-query",
                    useDoh = useDoh
                )

                "cleanbrowsing_family" -> DnsProviderProfile(
                    id = id,
                    primaryIp = "185.228.168.168",
                    secondaryIp = "185.228.169.168",
                    dohUrl = "https://doh.cleanbrowsing.org/doh/family-filter/",
                    useDoh = useDoh
                )

                "adguard_family" -> DnsProviderProfile(
                    id = id,
                    primaryIp = "94.140.14.15",
                    secondaryIp = "94.140.15.16",
                    dohUrl = "https://family.adguard-dns.com/dns-query",
                    useDoh = useDoh
                )

                "cloudflare_standard" -> DnsProviderProfile(
                    id = id,
                    primaryIp = "1.1.1.1",
                    secondaryIp = "1.0.0.1",
                    dohUrl = "https://cloudflare-dns.com/dns-query",
                    useDoh = useDoh
                )

                "quad9" -> DnsProviderProfile(
                    id = id,
                    primaryIp = "9.9.9.9",
                    secondaryIp = "149.112.112.112",
                    dohUrl = "https://dns.quad9.net/dns-query",
                    useDoh = useDoh
                )

                "custom" -> {
                    val primary = customPrimary?.takeIf { isValidIpLiteral(it) } ?: "1.1.1.3"
                    val secondary = customSecondary?.takeIf { isValidIpLiteral(it) } ?: primary
                    DnsProviderProfile(
                        id = "custom",
                        primaryIp = primary,
                        secondaryIp = secondary,
                        dohUrl = null,
                        useDoh = false
                    )
                }

                else -> DnsProviderProfile(
                    id = "cloudflare_family",
                    primaryIp = "1.1.1.3",
                    secondaryIp = "1.0.0.3",
                    dohUrl = "https://family.cloudflare-dns.com/dns-query",
                    useDoh = useDoh
                )
            }
        }

        fun isValidIpLiteral(value: String): Boolean {
            val trimmed = value.trim()
            if (trimmed.isEmpty()) return false
            val ipv4 = Regex("^((25[0-5]|2[0-4]\\d|[01]?\\d\\d?)\\.){3}(25[0-5]|2[0-4]\\d|[01]?\\d\\d?)$")
            if (ipv4.matches(trimmed)) return true
            // Basic IPv6 literal check (no DNS lookup on main thread)
            return trimmed.contains(':') && trimmed.all { it in '0'..'9' || it in 'a'..'f' || it in 'A'..'F' || it == ':' }
        }
    }
}

/**
 * Upstream DNS transport supporting UDP DNS, TCP DNS, and RFC 8484 DNS-over-HTTPS (DoH),
 * always protecting sockets via [VpnService.protect] and optional underlying [Network] binding
 * to prevent VPN routing loops.
 */
class UpstreamDnsClient(
    private val vpnService: VpnService,
    private val underlyingNetworkProvider: () -> Network?
) {

    fun query(
        dnsRequest: ByteArray,
        profile: DnsProviderProfile,
        preferTcp: Boolean = false
    ): ByteArray {
        if (profile.useDoh && !profile.dohUrl.isNullOrBlank()) {
            try {
                return queryDoh(dnsRequest, profile.dohUrl)
            } catch (_: Exception) {
                // Fall through to protected UDP/TCP upstream on transient DoH failure
            }
        }

        val servers = listOf(profile.primaryIp, profile.secondaryIp).distinct()
        var lastError: Exception? = null

        for (serverIp in servers) {
            try {
                if (preferTcp) {
                    return queryTcp(dnsRequest, serverIp)
                }
                val udpResponse = queryUdp(dnsRequest, serverIp)
                // If TC (truncated) bit is set, retry over TCP
                if (udpResponse.size >= 4 && (udpResponse[2].toInt() and 0x02) != 0) {
                    return queryTcp(dnsRequest, serverIp)
                }
                return udpResponse
            } catch (e: Exception) {
                lastError = e
            }
        }
        throw lastError ?: IOException("All upstream DNS servers failed")
    }

    private fun queryUdp(dnsRequest: ByteArray, serverIp: String): ByteArray {
        val socket = DatagramSocket()
        return socket.use { sock ->
            sock.soTimeout = 2500
            if (!vpnService.protect(sock)) {
                throw IOException("Failed to protect upstream UDP socket")
            }
            underlyingNetworkProvider()?.let { network ->
                runCatching { network.bindSocket(sock) }
            }
            val addr = InetAddress.getByName(serverIp)
            val outPacket = DatagramPacket(dnsRequest, dnsRequest.size, addr, 53)
            sock.send(outPacket)

            val buffer = ByteArray(4096)
            val inPacket = DatagramPacket(buffer, buffer.size)
            sock.receive(inPacket)
            buffer.copyOf(inPacket.length)
        }
    }

    private fun queryTcp(dnsRequest: ByteArray, serverIp: String): ByteArray {
        val socket = Socket()
        return socket.use { sock ->
            sock.soTimeout = 3000
            if (!vpnService.protect(sock)) {
                throw IOException("Failed to protect upstream TCP socket")
            }
            underlyingNetworkProvider()?.let { network ->
                runCatching { network.bindSocket(sock) }
            }
            sock.connect(InetSocketAddress(InetAddress.getByName(serverIp), 53), 2500)

            val out = DataOutputStream(sock.getOutputStream())
            out.writeShort(dnsRequest.size)
            out.write(dnsRequest)
            out.flush()

            val input = DataInputStream(sock.getInputStream())
            val len = input.readUnsignedShort()
            if (len <= 0 || len > 65535) {
                throw IOException("Invalid TCP DNS response length: $len")
            }
            val resp = ByteArray(len)
            input.readFully(resp)
            resp
        }
    }

    private fun queryDoh(dnsRequest: ByteArray, dohUrl: String): ByteArray {
        val conn = (URL(dohUrl).openConnection() as HttpsURLConnection).apply {
            requestMethod = "POST"
            doOutput = true
            connectTimeout = 3000
            readTimeout = 3000
            setRequestProperty("Content-Type", "application/dns-message")
            setRequestProperty("Accept", "application/dns-message")
            sslSocketFactory = ProtectedSslSocketFactory(vpnService, underlyingNetworkProvider)
        }
        return try {
            conn.outputStream.use { it.write(dnsRequest) }
            val code = conn.responseCode
            if (code !in 200..299) {
                throw IOException("DoH HTTP status $code")
            }
            conn.inputStream.use { input ->
                val out = ByteArrayOutputStream()
                val buf = ByteArray(1024)
                var read: Int
                while (input.read(buf).also { read = it } != -1) {
                    out.write(buf, 0, read)
                }
                out.toByteArray()
            }
        } finally {
            conn.disconnect()
        }
    }

    private class ProtectedSslSocketFactory(
        private val vpnService: VpnService,
        private val underlyingNetworkProvider: () -> Network?
    ) : SSLSocketFactory() {
        private val delegate = getDefault() as SSLSocketFactory

        private fun protectSocket(s: Socket): Socket {
            if (!vpnService.protect(s)) {
                throw IOException("Failed to protect DoH TLS socket")
            }
            underlyingNetworkProvider()?.let { network ->
                runCatching { network.bindSocket(s) }
            }
            return s
        }

        override fun getDefaultCipherSuites(): Array<String> = delegate.defaultCipherSuites
        override fun getSupportedCipherSuites(): Array<String> = delegate.supportedCipherSuites

        override fun createSocket(s: Socket, host: String, port: Int, autoClose: Boolean): Socket =
            protectSocket(delegate.createSocket(s, host, port, autoClose))

        override fun createSocket(host: String, port: Int): Socket {
            val raw = SocketFactory.getDefault().createSocket()
            protectSocket(raw)
            raw.connect(InetSocketAddress(host, port), 3000)
            return delegate.createSocket(raw, host, port, true)
        }

        override fun createSocket(host: String, port: Int, localHost: InetAddress, localPort: Int): Socket {
            val raw = SocketFactory.getDefault().createSocket()
            protectSocket(raw)
            raw.bind(InetSocketAddress(localHost, localPort))
            raw.connect(InetSocketAddress(host, port), 3000)
            return delegate.createSocket(raw, host, port, true)
        }

        override fun createSocket(host: InetAddress, port: Int): Socket {
            val raw = SocketFactory.getDefault().createSocket()
            protectSocket(raw)
            raw.connect(InetSocketAddress(host, port), 3000)
            return delegate.createSocket(raw, host.hostAddress, port, true)
        }

        override fun createSocket(address: InetAddress, port: Int, localAddress: InetAddress, localPort: Int): Socket {
            val raw = SocketFactory.getDefault().createSocket()
            protectSocket(raw)
            raw.bind(InetSocketAddress(localAddress, localPort))
            raw.connect(InetSocketAddress(address, port), 3000)
            return delegate.createSocket(raw, address.hostAddress, port, true)
        }
    }
}
