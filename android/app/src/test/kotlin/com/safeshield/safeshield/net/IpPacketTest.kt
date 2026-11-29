package com.safeshield.safeshield.net

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class IpPacketTest {

    @Test
    fun ipv4UdpDnsPacketRoundTrip() {
        val srcIp = byteArrayOf(10, 111, 222.toByte(), 1)
        val dstIp = byteArrayOf(10, 111, 222.toByte(), 2)
        val dnsQuery = DnsPacket.buildQuery("example.org", DnsPacket.TYPE_A, 0x4242)

        val packet = IpPacket.buildUdpResponse(
            ipVersion = 4,
            srcIp = srcIp,
            dstIp = dstIp,
            srcPort = 54321,
            dstPort = 53,
            payload = dnsQuery
        )

        val parsed = IpPacket.parse(packet)
        assertTrue(parsed is IpPacket.TransportPacket.Udp)
        val udp = parsed as IpPacket.TransportPacket.Udp
        assertEquals(4, udp.ipVersion)
        assertEquals(54321, udp.srcPort)
        assertEquals(53, udp.dstPort)
        assertArrayEquals(srcIp, udp.srcIp)
        assertArrayEquals(dstIp, udp.dstIp)
        assertArrayEquals(dnsQuery, udp.payload)
    }

    @Test
    fun ipv6UdpDnsPacketRoundTrip() {
        val srcIp = ByteArray(16).apply { this[0] = 0xFD.toByte(); this[15] = 1 }
        val dstIp = ByteArray(16).apply { this[0] = 0xFD.toByte(); this[15] = 2 }
        val dnsQuery = DnsPacket.buildQuery("ipv6.example.org", DnsPacket.TYPE_AAAA, 0x9911)

        val packet = IpPacket.buildUdpResponse(
            ipVersion = 6,
            srcIp = srcIp,
            dstIp = dstIp,
            srcPort = 40000,
            dstPort = 53,
            payload = dnsQuery
        )

        val parsed = IpPacket.parse(packet) as? IpPacket.TransportPacket.Udp
        assertNotNull(parsed)
        assertEquals(6, parsed!!.ipVersion)
        assertEquals(53, parsed.dstPort)
        assertArrayEquals(dnsQuery, parsed.payload)
    }

    @Test
    fun tcpDnsSessionManagerHandlesHandshakeAndFramedQuery() {
        val manager = TcpDnsSessionManager()
        val clientIp = byteArrayOf(10, 111, 222.toByte(), 1)
        val dnsIp = byteArrayOf(10, 111, 222.toByte(), 2)

        // 1. Client SYN
        val synPkt = IpPacket.buildTcpPacket(
            ipVersion = 4,
            srcIp = clientIp,
            dstIp = dnsIp,
            srcPort = 55555,
            dstPort = 53,
            seqNum = 1000L,
            ackNum = 0L,
            flags = IpPacket.TCP_SYN
        )
        val parsedSyn = IpPacket.parse(synPkt) as IpPacket.TransportPacket.Tcp
        val synAckList = manager.handlePacket(parsedSyn) { it }
        assertEquals(1, synAckList.size)
        val synAck = IpPacket.parse(synAckList[0]) as IpPacket.TransportPacket.Tcp
        assertEquals(IpPacket.TCP_SYN or IpPacket.TCP_ACK, synAck.flags)

        // 2. Client PSH+ACK with 2-byte length-prefixed DNS query
        val query = DnsPacket.buildQuery("tcp.example.com", DnsPacket.TYPE_A, 0x1122)
        val framed = ByteArray(2 + query.size)
        framed[0] = ((query.size ushr 8) and 0xFF).toByte()
        framed[1] = (query.size and 0xFF).toByte()
        System.arraycopy(query, 0, framed, 2, query.size)

        val dataPkt = IpPacket.buildTcpPacket(
            ipVersion = 4,
            srcIp = clientIp,
            dstIp = dnsIp,
            srcPort = 55555,
            dstPort = 53,
            seqNum = 1001L,
            ackNum = (synAck.seqNum + 1) and 0xFFFFFFFFL,
            flags = IpPacket.TCP_PSH or IpPacket.TCP_ACK,
            payload = framed
        )
        val parsedData = IpPacket.parse(dataPkt) as IpPacket.TransportPacket.Tcp
        val dataResp = manager.handlePacket(parsedData) { req ->
            val q = DnsPacket.parseQuery(req)!!
            DnsPacket.buildBlockedResponse(q, useNxDomain = true)
        }
        assertEquals(1, dataResp.size)
        val respTcp = IpPacket.parse(dataResp[0]) as IpPacket.TransportPacket.Tcp
        assertTrue(respTcp.payload.size > 2)
    }

    @Test
    fun malformedPacketsReturnNullSafely() {
        assertNull(IpPacket.parse(ByteArray(0)))
        assertNull(IpPacket.parse(ByteArray(12)))
        assertNull(IpPacket.parse(byteArrayOf(0x35, 0, 0, 20, 0, 0, 0, 0, 0, 17, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8)))
    }
}
