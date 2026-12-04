package com.example.ai_call_assistant

import android.os.Handler
import android.os.Looper
import android.telecom.Call
import android.telecom.VideoProfile
import io.flutter.plugin.common.EventChannel

object TelecomCallRegistry {
    private val calls = linkedMapOf<String, Call>()
    private val callbacks = mutableMapOf<String, Call.Callback>()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null

    fun setEventSink(sink: EventChannel.EventSink?) {
        eventSink = sink
        publish()
    }

    fun add(call: Call) {
        val callId = callId(call)
        calls[callId] = call
        val callback = object : Call.Callback() {
            override fun onStateChanged(call: Call, state: Int) {
                publish()
            }
        }
        callbacks[callId] = callback
        call.registerCallback(callback, mainHandler)
        publish()
    }

    fun remove(call: Call) {
        val callId = callId(call)
        callbacks.remove(callId)?.let(call::unregisterCallback)
        calls.remove(callId)
        publish()
    }

    fun answer(callId: String?): Boolean {
        val call = callId?.let(calls::get) ?: return false
        if (call.state != Call.STATE_RINGING) return false
        call.answer(VideoProfile.STATE_AUDIO_ONLY)
        return true
    }

    fun disconnect(callId: String?): Boolean {
        val call = callId?.let(calls::get) ?: return false
        if (call.state == Call.STATE_DISCONNECTED || call.state == Call.STATE_DISCONNECTING) {
            return false
        }
        call.disconnect()
        return true
    }

    fun currentSnapshot(): Map<String, Any>? = currentCall()?.let(::snapshot)

    private fun currentCall(): Call? =
        calls.values.firstOrNull { it.state == Call.STATE_RINGING }
            ?: calls.values.firstOrNull()

    private fun publish() {
        eventSink?.success(currentSnapshot())
    }

    private fun snapshot(call: Call): Map<String, Any> = mapOf(
        "callId" to callId(call),
        "state" to stateName(call.state),
    )

    private fun callId(call: Call): String =
        System.identityHashCode(call).toString()

    private fun stateName(state: Int): String = when (state) {
        Call.STATE_RINGING -> "RINGING"
        Call.STATE_DIALING -> "DIALING"
        Call.STATE_CONNECTING -> "CONNECTING"
        Call.STATE_ACTIVE -> "ACTIVE"
        Call.STATE_HOLDING -> "HOLDING"
        Call.STATE_DISCONNECTING -> "DISCONNECTING"
        Call.STATE_DISCONNECTED -> "DISCONNECTED"
        else -> "OTHER"
    }
}