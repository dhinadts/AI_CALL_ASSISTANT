package com.example.ai_call_assistant

import android.app.Activity
import android.app.role.RoleManager
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
	private var roleRequestResult: MethodChannel.Result? = null

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)

		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
			.setMethodCallHandler { call, result ->
				when (call.method) {
					"getStatus" -> result.success(getTelecomStatus())
					"requestDefaultDialer" -> requestDefaultDialer(result)
					"answerCall" -> result.success(
						TelecomCallRegistry.answer(call.argument<String>("callId")),
					)
					"disconnectCall" -> result.success(
						TelecomCallRegistry.disconnect(call.argument<String>("callId")),
					)
					else -> result.notImplemented()
				}
			}

		EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
			.setStreamHandler(object : EventChannel.StreamHandler {
				override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
					TelecomCallRegistry.setEventSink(events)
				}

				override fun onCancel(arguments: Any?) {
					TelecomCallRegistry.setEventSink(null)
				}
			})
	}

	@Suppress("DEPRECATION")
	override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
		super.onActivityResult(requestCode, resultCode, data)
		if (requestCode != REQUEST_DIALER_ROLE) return

		val held = resultCode == Activity.RESULT_OK && isDefaultDialer()
		roleRequestResult?.success(held)
		roleRequestResult = null
	}

	private fun getTelecomStatus(): Map<String, Any?> {
		val roleManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
			getSystemService(RoleManager::class.java)
		} else {
			null
		}
		val roleAvailable = roleManager?.isRoleAvailable(RoleManager.ROLE_DIALER) == true
		val isDefaultDialer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
			roleManager?.isRoleHeld(RoleManager.ROLE_DIALER) == true
		} else {
			false
		}

		return mapOf(
			"isAndroid" to true,
			"roleAvailable" to roleAvailable,
			"isDefaultDialer" to isDefaultDialer,
			"activeCall" to TelecomCallRegistry.currentSnapshot(),
		)
	}

	private fun isDefaultDialer(): Boolean =
		Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
			getSystemService(RoleManager::class.java)
				?.isRoleHeld(RoleManager.ROLE_DIALER) == true

	private fun requestDefaultDialer(result: MethodChannel.Result) {
		if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
			result.success(false)
			return
		}

		val roleManager = getSystemService(RoleManager::class.java)
		if (roleManager?.isRoleAvailable(RoleManager.ROLE_DIALER) != true) {
			result.success(false)
			return
		}
		if (roleManager.isRoleHeld(RoleManager.ROLE_DIALER)) {
			result.success(true)
			return
		}
		if (roleRequestResult != null) {
			result.error("role_request_in_progress", "Dialer role request is already open.", null)
			return
		}

		roleRequestResult = result
		try {
			@Suppress("DEPRECATION")
			startActivityForResult(
				roleManager.createRequestRoleIntent(RoleManager.ROLE_DIALER),
				REQUEST_DIALER_ROLE,
			)
		} catch (exception: Exception) {
			roleRequestResult = null
			result.error("role_request_failed", exception.message, null)
		}
	}

	private companion object {
		const val METHOD_CHANNEL = "com.dhinadts.ai_call_assistant/telecom"
		const val EVENT_CHANNEL = "com.dhinadts.ai_call_assistant/telecom_events"
		const val REQUEST_DIALER_ROLE = 7812
	}
}
