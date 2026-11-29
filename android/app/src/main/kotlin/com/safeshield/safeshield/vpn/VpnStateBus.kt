package com.safeshield.safeshield.vpn

import java.util.concurrent.CopyOnWriteArraySet
import java.util.concurrent.atomic.AtomicReference

enum class VpnState(val wireValue: String) {
    DISCONNECTED("disconnected"),
    CONNECTING("connecting"),
    PROTECTED("protected"),
    RECONNECTING("reconnecting"),
    DISCONNECTING("disconnecting"),
    PERMISSION_REQUIRED("permission_required"),
    ERROR("error")
}

data class VpnStatusSnapshot(
    val state: VpnState = VpnState.DISCONNECTED,
    val sessionStartedAtMs: Long? = null,
    val networkType: String = "Checking...",
    val privateDnsActive: Boolean = false,
    val privateDnsHost: String? = null,
    val todayBlockedCount: Long = 0L,
    val errorCode: String? = null,
    val errorMessage: String? = null
) {
    fun toMap(): Map<String, Any?> = mapOf(
        "type" to "status",
        "state" to state.wireValue,
        "sessionStartedAtMs" to sessionStartedAtMs,
        "networkType" to networkType,
        "privateDnsActive" to privateDnsActive,
        "privateDnsHost" to privateDnsHost,
        "todayBlockedCount" to todayBlockedCount,
        "errorCode" to errorCode,
        "errorMessage" to errorMessage
    )
}

/**
 * Thread-safe event bus synchronizing native VPN service state, blocked events,
 * and network diagnostics with Flutter's EventChannel.
 */
object VpnStateBus {
    interface Listener {
        fun onEvent(payload: Map<String, Any?>)
    }

    private val stateRef = AtomicReference(VpnStatusSnapshot())
    private val listeners = CopyOnWriteArraySet<Listener>()

    fun currentState(): VpnStatusSnapshot = stateRef.get()

    fun updateState(transform: (VpnStatusSnapshot) -> VpnStatusSnapshot) {
        val next = stateRef.updateAndGet(transform)
        broadcast(next.toMap())
    }

    fun emitBlockedEvent(domain: String, categoryId: String, reason: String, todayTotal: Long) {
        stateRef.updateAndGet { it.copy(todayBlockedCount = todayTotal) }
        broadcast(
            mapOf(
                "type" to "blocked_event",
                "timestampMs" to System.currentTimeMillis(),
                "domain" to domain,
                "categoryId" to categoryId,
                "reason" to reason,
                "todayBlockedCount" to todayTotal
            )
        )
    }

    fun emitUpdateProgress(percent: Int) {
        broadcast(
            mapOf(
                "type" to "update_progress",
                "percent" to percent
            )
        )
    }

    fun addListener(listener: Listener) {
        listeners.add(listener)
        listener.onEvent(stateRef.get().toMap())
    }

    fun removeListener(listener: Listener) {
        listeners.remove(listener)
    }

    private fun broadcast(payload: Map<String, Any?>) {
        for (listener in listeners) {
            runCatching { listener.onEvent(payload) }
        }
    }
}
