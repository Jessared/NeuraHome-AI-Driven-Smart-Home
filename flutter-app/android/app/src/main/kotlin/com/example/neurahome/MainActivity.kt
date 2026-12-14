package com.example.neurahome

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.*
import kotlin.concurrent.fixedRateTimer

class MainActivity : FlutterActivity() {
    private val METHOD_CHANNEL = "com.example.neurahome/channel"
    private val EVENT_CHANNEL = "com.example.neurahome/events"
    private var eventSink: EventChannel.EventSink? = null
    private var timer: Timer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "sendCommand") {
                val command = call.argument<String>("command")
                val response = handleNativeCommand(command)
                result.success(response)

                // Send feedback to Flutter via EventChannel
                eventSink?.success("Native processed: $command")
            } else {
                result.notImplemented()
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
                startSendingNativeEvents()
            }

            override fun onCancel(arguments: Any?) {
                stopSendingNativeEvents()
            }
        })
    }

    private fun handleNativeCommand(command: String?): String {
        println("Received command from Flutter: $command")
        return "Native Android received: '$command'"
    }

    private fun startSendingNativeEvents() {
        timer = fixedRateTimer("nativeEventTimer", false, 0L, 5000L) {
            eventSink?.success("Native event at ${Date()}")
        }
    }

    private fun stopSendingNativeEvents() {
        timer?.cancel()
        timer = null
    }
}
