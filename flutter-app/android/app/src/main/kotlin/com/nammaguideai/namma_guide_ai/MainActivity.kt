package com.nammaguideai.namma_guide_ai

import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nammaguideai/accessibility").setMethodCallHandler { call, result ->
            when (call.method) {
                "setHighlight" -> { NammaAccessibilityService.setHighlight(call.argument<String>("elementId")); result.success(null) }
                "startBackgroundGuidance" -> {
                    val started = NammaAccessibilityService.startGuidance(
                        call.argument<String>("sessionId") ?: "",
                        call.argument<String>("workflow") ?: "",
                        call.argument<String>("baseUrl") ?: "",
                        call.argument<String>("token") ?: "",
                    )
                    result.success(started)
                }
                "stopBackgroundGuidance" -> { NammaAccessibilityService.stopGuidance(); result.success(null) }
                "openAccessibilitySettings" -> { startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)); result.success(null) }
                "isAccessibilityEnabled" -> result.success(NammaAccessibilityService.enabled())
                else -> result.notImplemented()
            }
        }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nammaguideai/accessibility_events").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { NammaAccessibilityService.eventSink = events }
            override fun onCancel(arguments: Any?) { NammaAccessibilityService.eventSink = null }
        })
    }
}
