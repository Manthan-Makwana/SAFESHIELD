package com.safeshield.safeshield.net

import java.util.concurrent.ConcurrentHashMap

/**
 * IPv4/IPv6 + UDP/TCP packet parser, builder, and checksum engine for the local TUN interface.
 * Supports both UDP DNS (port 53) and stateful TCP DNS (port 53) over IPv4 and IPv6.
 */
object IpPacket {

    const val PROTO_TCP = 6
    const val PROTO_UDP = 17

    const val TCP_FIN = 0x01
    const val TCP_SYN = 0x02
    const val TCP_RST = 0x04
    const val TCP_PSH = 0x08
    const val TCP_ACK = 0x10

    sealed class TransportPacket {
        abstract val ipVersion: Int
        abstract val srcIp: ByteArray
        abstract val dstIp: ByteArray
        abstract val srcPort: Int
        abstract val dstPort: Int

        data class Udp(
            override val ipVersion: Int,
            override val srcIp: ByteArray,
            override val dstIp: ByteArray,
            override val srcPort: Int,
            override val dstPort: Int,
            val payload: ByteArray
        ) : TransportPacket()

        data class Tcp(
            override val ipVersion: Int,
            override val srcIp: ByteArray,
            override val dstIp: ByteArray,
            override val srcPort: Int,
            override val dstPort: Int,
            val seqNum: Long,
            val ackNum: Long,
            val flags: Int,
            val payload: ByteArray
        ) : TransportPacket()
    }

    fun parse(packet: ByteArray, length: Int = packet.size): TransportPacket? {
        if (length < 20 || length > packet.size) return null
        val version = (packet[0].toInt() ushr 4) and 0x0F
        return when (version) {
            4 -> parseIpv4(packet, length)
            6 -> parseIpv6(packet, length)
            else -> null
        }
    }

    private fun parseIpv4(packet: ByteArray, length: Int): TransportPacket? {
        val ihl = (packet[0].toInt() and 0x0F) * 4
        if (ihl < 20 || ihl > length) return null
        val totalLen = u16(packet, 2)
        if (totalLen < ihl || totalLen > length) return null
        val proto = packet[9].toInt() and 0xFF
        val srcIp = packet.copyOfRange(12, 16)
        val dstIp = packet.copyOfRange(16, 20)
        return parseTransport(4, proto, srcIp, dstIp, packet, ihl, totalLen)
    }

    private fun parseIpv6(packet: ByteArray, length: Int): TransportPacket? {
        if (length < 40) return null
        val payloadLen = u16(packet, 4)
        val totalLen = (40 + payloadLen).coerceAtMost(length)
        var nextHeader = packet[6].toInt() and 0xFF
        val srcIp = packet.copyOfRange(8, 24)
        val dstIp = packet.copyOfRange(24, 40)
        var offset = 40
        var extCount = 0

        // Safely skip standard IPv6 extension headers (Hop-by-Hop=0, Routing=43, Fragment=44, DestOpts=60)
        while (extCount < 6 && (nextHeader == 0 || nextHeader == 43 || nextHeader == 44 || nextHeader == 60)) {
            if (offset + 2 > totalLen) return null
            val hdrNext = packet[offset].toInt() and 0xFF
            val extLen = if (nextHeader == 44) 8 else ((packet[offset + 1].toInt() and 0xFF) + 1) * 8
            if (offset + extLen > totalLen) return null
            offset += extLen
            nextHeader = hdrNext
            extCount++
        }

        return parseTransport(6, nextHeader, srcIp, dstIp, packet, offset, totalLen)
    }

    private fun parseTransport(
        ipVersion: Int,
        proto: Int,
        srcIp: ByteArray,
        dstIp: ByteArray,
        packet: ByteArray,
        offset: Int,
        totalLen: Int
    ): TransportPacket? {
        return when (proto) {
            PROTO_UDP -> {
                if (offset + 8 > totalLen) return null
                val srcPort = u16(packet, offset)
                val dstPort = u16(packet, offset + 2)
                val udpLen = u16(packet, offset + 4)
                val end = (offset + udpLen).coerceAtMost(totalLen)
                if (end < offset + 8) return null
                TransportPacket.Udp(
                    ipVersion = ipVersion,
                    srcIp = srcIp,
                    dstIp = dstIp,
                    srcPort = srcPort,
                    dstPort = dstPort,
                    payload = packet.copyOfRange(offset + 8, end)
                )
            }

            PROTO_TCP -> {
                if (offset + 20 > totalLen) return null
                val srcPort = u16(packet, offset)
                val dstPort = u16(packet, offset + 2)
                val seqNum = u32(packet, offset + 4)
                val ackNum = u32(packet, offset + 8)
                val dataOffset = ((packet[offset + 12].toInt() ushr 4) and 0x0F) * 4
                if (dataOffset < 20 || offset + dataOffset > totalLen) return null
                val flags = packet[offset + 13].toInt() and 0x3F
                val payload = packet.copyOfRange(offset + dataOffset, totalLen)
                TransportPacket.Tcp(
                    ipVersion = ipVersion,
                    srcIp = srcIp,
                    dstIp = dstIp,
                    srcPort = srcPort,
                    dstPort = dstPort,
                    seqNum = seqNum,
                    ackNum = ackNum,
                    flags = flags,
                    payload = payload
                )
            }

            else -> null
        }
    }

    fun buildUdpResponse(
        ipVersion: Int,
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        payload: ByteArray
    ): ByteArray {
        val udpLen = 8 + payload.size
        val ipHeaderLen = if (ipVersion == 4) 20 else 40
        val out = ByteArray(ipHeaderLen + udpLen)

        if (ipVersion == 4) {
            writeIpv4Header(out, PROTO_UDP, srcIp, dstIp, udpLen)
        } else {
            writeIpv6Header(out, PROTO_UDP, srcIp, dstIp, udpLen)
        }

        val t = ipHeaderLen
        writeU16(out, t, srcPort)
        writeU16(out, t + 2, dstPort)
        writeU16(out, t + 4, udpLen)
        writeU16(out, t + 6, 0)
        System.arraycopy(payload, 0, out, t + 8, payload.size)

        val csum = transportChecksum(ipVersion, PROTO_UDP, srcIp, dstIp, out, t, udpLen)
        // UDP checksum 0 is transmitted as 0xFFFF in RFC 768 / mandatory in IPv6
        writeU16(out, t + 6, if (csum == 0) 0xFFFF else csum)
        return out
    }

    fun buildTcpPacket(
        ipVersion: Int,
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        seqNum: Long,
        ackNum: Long,
        flags: Int,
        payload: ByteArray = ByteArray(0)
    ): ByteArray {
        val tcpLen = 20 + payload.size
        val ipHeaderLen = if (ipVersion == 4) 20 else 40
        val out = ByteArray(ipHeaderLen + tcpLen)

        if (ipVersion == 4) {
            writeIpv4Header(out, PROTO_TCP, srcIp, dstIp, tcpLen)
        } else {
            writeIpv6Header(out, PROTO_TCP, srcIp, dstIp, tcpLen)
        }

        val t = ipHeaderLen
        writeU16(out, t, srcPort)
        writeU16(out, t + 2, dstPort)
        writeU32(out, t + 4, seqNum)
        writeU32(out, t + 8, ackNum)
        out[t + 12] = 0x50.toByte() // 20-byte header
        out[t + 13] = (flags and 0x3F).toByte()
        writeU16(out, t + 14, 65535) // window size
        writeU16(out, t + 16, 0) // checksum placeholder
        writeU16(out, t + 18, 0) // urgent pointer
        if (payload.isNotEmpty()) {
            System.arraycopy(payload, 0, out, t + 20, payload.size)
        }

        val csum = transportChecksum(ipVersion, PROTO_TCP, srcIp, dstIp, out, t, tcpLen)
        writeU16(out, t + 16, csum)
        return out
    }

    private fun writeIpv4Header(
        out: ByteArray,
        proto: Int,
        srcIp: ByteArray,
        dstIp: ByteArray,
        payloadLen: Int
    ) {
        val totalLen = 20 + payloadLen
        out[0] = 0x45.toByte()
        out[1] = 0
        writeU16(out, 2, totalLen)
        writeU16(out, 4, 0) // ID
        writeU16(out, 6, 0x4000) // Don't Fragment
        out[8] = 64 // TTL
        out[9] = proto.toByte()
        writeU16(out, 10, 0)
        System.arraycopy(srcIp, 0, out, 12, 4)
        System.arraycopy(dstIp, 0, out, 16, 4)
        val csum = onesComplementChecksum(out, 0, 20, 0L)
        writeU16(out, 10, csum)
    }

    private fun writeIpv6Header(
        out: ByteArray,
        proto: Int,
        srcIp: ByteArray,
        dstIp: ByteArray,
        payloadLen: Int
    ) {
        out[0] = 0x60.toByte()
        out[1] = 0
        out[2] = 0
        out[3] = 0
        writeU16(out, 4, payloadLen)
        out[6] = proto.toByte()
        out[7] = 64 // Hop limit
        System.arraycopy(srcIp, 0, out, 8, 16)
        System.arraycopy(dstIp, 0, out, 24, 16)
    }

    private fun transportChecksum(
        ipVersion: Int,
        proto: Int,
        srcIp: ByteArray,
        dstIp: ByteArray,
        buf: ByteArray,
        offset: Int,
        len: Int
    ): Int {
        var sum = 0L
        sum = sumWords(sum, srcIp, 0, srcIp.size)
        sum = sumWords(sum, dstIp, 0, dstIp.size)
        sum += proto.toLong()
        sum += len.toLong()
        return onesComplementChecksum(buf, offset, len, sum)
    }

    private fun sumWords(initial: Long, buf: ByteArray, offset: Int, len: Int): Long {
        var sum = initial
        var i = 0
        while (i + 1 < len) {
            val word = ((buf[offset + i].toInt() and 0xFF) shl 8) or (buf[offset + i + 1].toInt() and 0xFF)
            sum += word.toLong()
            i += 2
        }
        if (i < len) {
            sum += ((buf[offset + i].toInt() and 0xFF) shl 8).toLong()
        }
        return sum
    }

    private fun onesComplementChecksum(buf: ByteArray, offset: Int, len: Int, initialSum: Long): Int {
        var sum = sumWords(initialSum, buf, offset, len)
        while ((sum ushr 16) != 0L) {
            sum = (sum and 0xFFFFL) + (sum ushr 16)
        }
        return (sum.inv() and 0xFFFFL).toInt()
    }

    private fun u16(buf: ByteArray, offset: Int): Int =
        ((buf[offset].toInt() and 0xFF) shl 8) or (buf[offset + 1].toInt() and 0xFF)

    private fun u32(buf: ByteArray, offset: Int): Long =
        ((buf[offset].toLong() and 0xFF) shl 24) or
            ((buf[offset + 1].toLong() and 0xFF) shl 16) or
            ((buf[offset + 2].toLong() and 0xFF) shl 8) or
            (buf[offset + 3].toLong() and 0xFF)

    private fun writeU16(buf: ByteArray, offset: Int, value: Int) {
        buf[offset] = ((value ushr 8) and 0xFF).toByte()
        buf[offset + 1] = (value and 0xFF).toByte()
    }

    private fun writeU32(buf: ByteArray, offset: Int, value: Long) {
        buf[offset] = ((value ushr 24) and 0xFF).toByte()
        buf[offset + 1] = ((value ushr 16) and 0xFF).toByte()
        buf[offset + 2] = ((value ushr 8) and 0xFF).toByte()
        buf[offset + 3] = (value and 0xFF).toByte()
    }
}

/**
 * Lightweight stateful DNS-over-TCP session manager for port-53 TCP DNS queries arriving
 * on the TUN interface (e.g., when a response was truncated or an app uses TCP DNS directly).
 */
class TcpDnsSessionManager {
    private data class Key(
        val ipVersion: Int,
        val clientIpHex: String,
        val clientPort: Int,
        val serverPort: Int
    )

    private class Session(
        var serverSeq: Long,
        var clientAck: Long,
        val buffer: MutableList<Byte> = ArrayList(),
        var lastActivityMs: Long = System.currentTimeMillis()
    )

    private val sessions = ConcurrentHashMap<Key, Session>()

    fun handlePacket(
        pkt: IpPacket.TransportPacket.Tcp,
        resolveDns: (ByteArray) -> ByteArray
    ): List<ByteArray> {
        cleanupExpired()
        val key = Key(pkt.ipVersion, pkt.srcIp.joinToString("") { "%02x".format(it) }, pkt.srcPort, pkt.dstPort)
        val responses = ArrayList<ByteArray>(2)

        if ((pkt.flags and IpPacket.TCP_RST) != 0) {
            sessions.remove(key)
            return emptyList()
        }

        if ((pkt.flags and IpPacket.TCP_SYN) != 0 && (pkt.flags and IpPacket.TCP_ACK) == 0) {
            val initialSeq = (System.nanoTime() and 0x7FFFFFFFL)
            val ack = (pkt.seqNum + 1) and 0xFFFFFFFFL
            sessions[key] = Session(serverSeq = (initialSeq + 1) and 0xFFFFFFFFL, clientAck = ack)
            responses.add(
                IpPacket.buildTcpPacket(
                    ipVersion = pkt.ipVersion,
                    srcIp = pkt.dstIp,
                    dstIp = pkt.srcIp,
                    srcPort = pkt.dstPort,
                    dstPort = pkt.srcPort,
                    seqNum = initialSeq,
                    ackNum = ack,
                    flags = IpPacket.TCP_SYN or IpPacket.TCP_ACK
                )
            )
            return responses
        }

        val session = sessions[key] ?: return emptyList()
        session.lastActivityMs = System.currentTimeMillis()

        if (pkt.payload.isNotEmpty()) {
            session.clientAck = (pkt.seqNum + pkt.payload.size) and 0xFFFFFFFFL
            for (b in pkt.payload) session.buffer.add(b)

            // TCP DNS frames start with a 2-byte big-endian length prefix (RFC 1035 Section 4.2.2)
            while (session.buffer.size >= 2) {
                val frameLen = ((session.buffer[0].toInt() and 0xFF) shl 8) or (session.buffer[1].toInt() and 0xFF)
                if (frameLen <= 0 || frameLen > 65535) {
                    sessions.remove(key)
                    return responses
                }
                if (session.buffer.size < 2 + frameLen) break

                val dnsQuery = ByteArray(frameLen)
                for (i in 0 until frameLen) {
                    dnsQuery[i] = session.buffer[2 + i]
                }
                repeat(2 + frameLen) { session.buffer.removeAt(0) }

                val dnsResp = resolveDns(dnsQuery)
                val framed = ByteArray(2 + dnsResp.size)
                framed[0] = ((dnsResp.size ushr 8) and 0xFF).toByte()
                framed[1] = (dnsResp.size and 0xFF).toByte()
                System.arraycopy(dnsResp, 0, framed, 2, dnsResp.size)

                responses.add(
                    IpPacket.buildTcpPacket(
                        ipVersion = pkt.ipVersion,
                        srcIp = pkt.dstIp,
                        dstIp = pkt.srcIp,
                        srcPort = pkt.dstPort,
                        dstPort = pkt.srcPort,
                        seqNum = session.serverSeq,
                        ackNum = session.clientAck,
                        flags = IpPacket.TCP_PSH or IpPacket.TCP_ACK,
                        payload = framed
                    )
                )
                session.serverSeq = (session.serverSeq + framed.size) and 0xFFFFFFFFL
            }
        }

        if ((pkt.flags and IpPacket.TCP_FIN) != 0) {
            session.clientAck = (pkt.seqNum + pkt.payload.size + 1) and 0xFFFFFFFFL
            responses.add(
                IpPacket.buildTcpPacket(
                    ipVersion = pkt.ipVersion,
                    srcIp = pkt.dstIp,
                    dstIp = pkt.srcIp,
                    srcPort = pkt.dstPort,
                    dstPort = pkt.srcPort,
                    seqNum = session.serverSeq,
                    ackNum = session.clientAck,
                    flags = IpPacket.TCP_FIN or IpPacket.TCP_ACK
                )
            )
            sessions.remove(key)
        }

        return responses
    }

    private fun cleanupExpired() {
        val now = System.currentTimeMillis()
        val it = sessions.entries.iterator()
        while (it.hasNext()) {
            if (now - it.next().value.lastActivityMs > 30_000L) {
                it.remove()
            }
        }
    }

    fun clear() {
        sessions.clear()
    }
}
