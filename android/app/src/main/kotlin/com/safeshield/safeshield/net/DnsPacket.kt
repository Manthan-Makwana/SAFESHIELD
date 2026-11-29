package com.safeshield.safeshield.net

import java.io.ByteArrayOutputStream
import java.net.InetAddress
import java.nio.charset.StandardCharsets

/**
 * RFC 1035 DNS wire-format parser and response builder with strict bounds checking
 * and compression-pointer loop protection.
 */
object DnsPacket {

    const val TYPE_A = 1
    const val TYPE_CNAME = 5
    const val TYPE_SOA = 6
    const val TYPE_AAAA = 28
    const val TYPE_OPT = 41
    const val TYPE_HTTPS = 65

    const val CLASS_IN = 1

    const val RCODE_NOERROR = 0
    const val RCODE_NXDOMAIN = 3
    const val RCODE_SERVFAIL = 2

    data class ParsedQuery(
        val transactionId: Int,
        val flags: Int,
        val questionName: String,
        val qType: Int,
        val qClass: Int,
        val questionEndOffset: Int,
        val rawPacket: ByteArray
    )

    /**
     * Parses an incoming DNS query packet. Returns `null` if malformed, non-query, or unsupported.
     */
    fun parseQuery(data: ByteArray, length: Int = data.size): ParsedQuery? {
        if (length < 12 || length > data.size) return null

        val id = ((data[0].toInt() and 0xFF) shl 8) or (data[1].toInt() and 0xFF)
        val flags = ((data[2].toInt() and 0xFF) shl 8) or (data[3].toInt() and 0xFF)
        val isResponse = (flags and 0x8000) != 0
        if (isResponse) return null

        val qdCount = ((data[4].toInt() and 0xFF) shl 8) or (data[5].toInt() and 0xFF)
        if (qdCount < 1) return null

        val nameResult = readDnsName(data, length, 12) ?: return null
        val qEnd = nameResult.nextOffset + 4
        if (qEnd > length) return null

        val qType = ((data[nameResult.nextOffset].toInt() and 0xFF) shl 8) or
            (data[nameResult.nextOffset + 1].toInt() and 0xFF)
        val qClass = ((data[nameResult.nextOffset + 2].toInt() and 0xFF) shl 8) or
            (data[nameResult.nextOffset + 3].toInt() and 0xFF)

        return ParsedQuery(
            transactionId = id,
            flags = flags,
            questionName = nameResult.name,
            qType = qType,
            qClass = qClass,
            questionEndOffset = qEnd,
            rawPacket = data.copyOf(length)
        )
    }

    /**
     * Builds an NXDOMAIN (or 0.0.0.0 / :: sinkhole) DNS response matching the query's ID & Question.
     * Short TTL (5 seconds) ensures allowlist/category toggles take effect quickly.
     */
    fun buildBlockedResponse(
        query: ParsedQuery,
        useNxDomain: Boolean = true,
        ttlSeconds: Int = 5
    ): ByteArray {
        val out = ByteArrayOutputStream(query.questionEndOffset + 48)
        val rdBit = query.flags and 0x0100

        if (useNxDomain) {
            // Header: QR=1, AA=0, TC=0, RD=copied, RA=1, RCODE=3 (NXDOMAIN)
            writeU16(out, query.transactionId)
            writeU16(out, 0x8080 or rdBit or RCODE_NXDOMAIN)
            writeU16(out, 1) // QDCOUNT
            writeU16(out, 0) // ANCOUNT
            writeU16(out, 0) // NSCOUNT
            writeU16(out, 0) // ARCOUNT
            // Original question bytes
            out.write(query.rawPacket, 12, query.questionEndOffset - 12)
            return out.toByteArray()
        }

        // Sinkhole A=0.0.0.0 / AAAA=:: when requested, else NOERROR empty answer
        val hasSinkholeAnswer = query.qType == TYPE_A || query.qType == TYPE_AAAA
        writeU16(out, query.transactionId)
        writeU16(out, 0x8080 or rdBit or RCODE_NOERROR)
        writeU16(out, 1) // QDCOUNT
        writeU16(out, if (hasSinkholeAnswer) 1 else 0) // ANCOUNT
        writeU16(out, 0) // NSCOUNT
        writeU16(out, 0) // ARCOUNT
        out.write(query.rawPacket, 12, query.questionEndOffset - 12)

        if (hasSinkholeAnswer) {
            // Pointer to QNAME at offset 12 (0xC00C)
            writeU16(out, 0xC00C)
            writeU16(out, query.qType)
            writeU16(out, CLASS_IN)
            writeU32(out, ttlSeconds.toLong())
            if (query.qType == TYPE_A) {
                writeU16(out, 4)
                out.write(byteArrayOf(0, 0, 0, 0))
            } else {
                writeU16(out, 16)
                out.write(ByteArray(16))
            }
        }
        return out.toByteArray()
    }

    /**
     * Builds a SERVFAIL response when upstream DNS is unreachable or offline.
     */
    fun buildServFailResponse(query: ParsedQuery): ByteArray {
        val out = ByteArrayOutputStream(query.questionEndOffset)
        val rdBit = query.flags and 0x0100
        writeU16(out, query.transactionId)
        writeU16(out, 0x8080 or rdBit or RCODE_SERVFAIL)
        writeU16(out, 1)
        writeU16(out, 0)
        writeU16(out, 0)
        writeU16(out, 0)
        out.write(query.rawPacket, 12, query.questionEndOffset - 12)
        return out.toByteArray()
    }

    /**
     * Builds a standard DNS query packet for `domain` and `qType` (used to resolve SafeSearch VIPs).
     */
    fun buildQuery(domain: String, qType: Int, transactionId: Int = 0x5353): ByteArray {
        val out = ByteArrayOutputStream(64)
        writeU16(out, transactionId)
        writeU16(out, 0x0100) // RD=1
        writeU16(out, 1) // QDCOUNT
        writeU16(out, 0)
        writeU16(out, 0)
        writeU16(out, 0)

        for (label in domain.split('.')) {
            val bytes = label.toByteArray(StandardCharsets.US_ASCII)
            out.write(bytes.size and 0x3F)
            out.write(bytes)
        }
        out.write(0)
        writeU16(out, qType)
        writeU16(out, CLASS_IN)
        return out.toByteArray()
    }

    /**
     * Builds an A or AAAA response for `query` containing the resolved SafeSearch VIP addresses.
     */
    fun buildAddressResponse(
        query: ParsedQuery,
        addresses: List<InetAddress>,
        ttlSeconds: Int = 300
    ): ByteArray {
        val filtered = addresses.filter {
            (query.qType == TYPE_A && it.address.size == 4) ||
                (query.qType == TYPE_AAAA && it.address.size == 16)
        }
        val out = ByteArrayOutputStream(query.questionEndOffset + filtered.size * 28)
        val rdBit = query.flags and 0x0100
        writeU16(out, query.transactionId)
        writeU16(out, 0x8080 or rdBit or RCODE_NOERROR)
        writeU16(out, 1)
        writeU16(out, filtered.size)
        writeU16(out, 0)
        writeU16(out, 0)
        out.write(query.rawPacket, 12, query.questionEndOffset - 12)

        for (addr in filtered) {
            writeU16(out, 0xC00C)
            writeU16(out, query.qType)
            writeU16(out, CLASS_IN)
            writeU32(out, ttlSeconds.toLong())
            writeU16(out, addr.address.size)
            out.write(addr.address)
        }
        return out.toByteArray()
    }

    /**
     * Extracts A / AAAA record InetAddresses from an upstream DNS response.
     */
    fun extractAddresses(response: ByteArray, length: Int = response.size): List<InetAddress> {
        if (length < 12 || length > response.size) return emptyList()
        val qdCount = ((response[4].toInt() and 0xFF) shl 8) or (response[5].toInt() and 0xFF)
        val anCount = ((response[6].toInt() and 0xFF) shl 8) or (response[7].toInt() and 0xFF)
        var offset = 12

        for (i in 0 until qdCount) {
            val name = readDnsName(response, length, offset) ?: return emptyList()
            offset = name.nextOffset + 4
            if (offset > length) return emptyList()
        }

        val result = ArrayList<InetAddress>(anCount)
        for (i in 0 until anCount) {
            val name = readDnsName(response, length, offset) ?: break
            offset = name.nextOffset
            if (offset + 10 > length) break
            val rType = ((response[offset].toInt() and 0xFF) shl 8) or (response[offset + 1].toInt() and 0xFF)
            val rdLen = ((response[offset + 8].toInt() and 0xFF) shl 8) or (response[offset + 9].toInt() and 0xFF)
            offset += 10
            if (offset + rdLen > length) break
            if ((rType == TYPE_A && rdLen == 4) || (rType == TYPE_AAAA && rdLen == 16)) {
                val addrBytes = response.copyOfRange(offset, offset + rdLen)
                runCatching { InetAddress.getByAddress(addrBytes) }.onSuccess { result.add(it) }
            }
            offset += rdLen
        }
        return result
    }

    /**
     * Extracts minimum answer TTL from a DNS response for bounded caching.
     */
    fun extractMinTtlSeconds(response: ByteArray, length: Int = response.size): Int {
        if (length < 12 || length > response.size) return 30
        val qdCount = ((response[4].toInt() and 0xFF) shl 8) or (response[5].toInt() and 0xFF)
        val anCount = ((response[6].toInt() and 0xFF) shl 8) or (response[7].toInt() and 0xFF)
        if (anCount == 0) return 30
        var offset = 12

        for (i in 0 until qdCount) {
            val name = readDnsName(response, length, offset) ?: return 30
            offset = name.nextOffset + 4
            if (offset > length) return 30
        }

        var minTtl = Int.MAX_VALUE
        for (i in 0 until anCount) {
            val name = readDnsName(response, length, offset) ?: break
            offset = name.nextOffset
            if (offset + 10 > length) break
            val ttl = ((response[offset + 4].toInt() and 0x7F) shl 24) or
                ((response[offset + 5].toInt() and 0xFF) shl 16) or
                ((response[offset + 6].toInt() and 0xFF) shl 8) or
                (response[offset + 7].toInt() and 0xFF)
            val rdLen = ((response[offset + 8].toInt() and 0xFF) shl 8) or (response[offset + 9].toInt() and 0xFF)
            offset += 10
            if (offset + rdLen > length) break
            if (ttl < minTtl) minTtl = ttl
            offset += rdLen
        }
        return if (minTtl == Int.MAX_VALUE) 30 else minTtl.coerceIn(30, 3600)
    }

    /**
     * Patches the 2-byte Transaction ID in a cached DNS response.
     */
    fun withTransactionId(response: ByteArray, transactionId: Int): ByteArray {
        val copy = response.copyOf()
        if (copy.size >= 2) {
            copy[0] = ((transactionId ushr 8) and 0xFF).toByte()
            copy[1] = (transactionId and 0xFF).toByte()
        }
        return copy
    }

    private data class NameReadResult(val name: String, val nextOffset: Int)

    private fun readDnsName(data: ByteArray, length: Int, startOffset: Int): NameReadResult? {
        val sb = StringBuilder(64)
        var offset = startOffset
        var jumped = false
        var endOffset = -1
        var jumps = 0

        while (offset < length) {
            val len = data[offset].toInt() and 0xFF
            if (len == 0) {
                if (!jumped) endOffset = offset + 1
                break
            }
            if ((len and 0xC0) == 0xC0) {
                if (offset + 1 >= length) return null
                val ptr = ((len and 0x3F) shl 8) or (data[offset + 1].toInt() and 0xFF)
                if (ptr >= length || jumps >= 16) return null
                if (!jumped) endOffset = offset + 2
                jumped = true
                offset = ptr
                jumps++
                continue
            }
            if ((len and 0xC0) != 0) return null
            offset++
            if (offset + len > length) return null
            if (sb.isNotEmpty()) sb.append('.')
            sb.append(String(data, offset, len, StandardCharsets.US_ASCII))
            offset += len
        }

        if (endOffset < 0) return null
        return NameReadResult(sb.toString(), endOffset)
    }

    private fun writeU16(out: ByteArrayOutputStream, value: Int) {
        out.write((value ushr 8) and 0xFF)
        out.write(value and 0xFF)
    }

    private fun writeU32(out: ByteArrayOutputStream, value: Long) {
        out.write(((value ushr 24) and 0xFF).toInt())
        out.write(((value ushr 16) and 0xFF).toInt())
        out.write(((value ushr 8) and 0xFF).toInt())
        out.write((value and 0xFF).toInt())
    }
}
