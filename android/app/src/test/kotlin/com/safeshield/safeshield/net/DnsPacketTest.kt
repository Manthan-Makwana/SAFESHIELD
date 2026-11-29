package com.safeshield.safeshield.net

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.net.InetAddress

class DnsPacketTest {

    @Test
    fun parseQueryAndBuildBlockedNxDomainResponse() {
        val raw = DnsPacket.buildQuery("ads.example.com", DnsPacket.TYPE_A, transactionId = 0x1234)
        val parsed = DnsPacket.parseQuery(raw)
        assertNotNull(parsed)
        assertEquals(0x1234, parsed!!.transactionId)
        assertEquals("ads.example.com", parsed.questionName)
        assertEquals(DnsPacket.TYPE_A, parsed.qType)

        val blocked = DnsPacket.buildBlockedResponse(parsed, useNxDomain = true)
        assertEquals(0x12, blocked[0].toInt() and 0xFF)
        assertEquals(0x34, blocked[1].toInt() and 0xFF)
        // QR=1 (0x80) & RCODE=3 (NXDOMAIN)
        assertTrue((blocked[2].toInt() and 0x80) != 0)
        assertEquals(DnsPacket.RCODE_NXDOMAIN, blocked[3].toInt() and 0x0F)
    }

    @Test
    fun buildAddressResponseAndExtractAddressesRoundTrip() {
        val queryRaw = DnsPacket.buildQuery("www.google.com", DnsPacket.TYPE_A, transactionId = 0xABCD)
        val parsed = DnsPacket.parseQuery(queryRaw)!!
        val vip = InetAddress.getByAddress(byteArrayOf(216.toByte(), 239.toByte(), 38, 120))
        val resp = DnsPacket.buildAddressResponse(parsed, listOf(vip), ttlSeconds = 300)

        val extracted = DnsPacket.extractAddresses(resp)
        assertEquals(1, extracted.size)
        assertEquals(vip, extracted[0])
        assertEquals(300, DnsPacket.extractMinTtlSeconds(resp))

        val patched = DnsPacket.withTransactionId(resp, 0x7788)
        assertEquals(0x77, patched[0].toInt() and 0xFF)
        assertEquals(0x88, patched[1].toInt() and 0xFF)
    }

    @Test
    fun compressionPointerLoopDoesNotHang() {
        // Malformed DNS packet with self-referential compression pointer at offset 12 -> 0xC00C
        val malformed = byteArrayOf(
            0x00, 0x01, 0x01, 0x00,
            0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
            0xC0.toByte(), 0x0C, 0x00, 0x01, 0x00, 0x01
        )
        assertNull(DnsPacket.parseQuery(malformed))
    }
}
