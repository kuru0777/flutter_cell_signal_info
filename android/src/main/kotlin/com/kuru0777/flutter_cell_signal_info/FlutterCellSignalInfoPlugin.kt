package com.kuru0777.flutter_cell_signal_info

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Connects the Dart API to the readers. It holds no measurements of its own. */
class FlutterCellSignalInfoPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var headingChannel: EventChannel
    private lateinit var access: Access
    private lateinit var cells: CellReader
    private lateinit var wifi: WifiReader
    private lateinit var heading: HeadingReader

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context = binding.applicationContext
        access = Access(context)
        cells = CellReader(context, access)
        wifi = WifiReader(context)

        channel = MethodChannel(binding.binaryMessenger, "flutter_cell_signal_info")
        channel.setMethodCallHandler(this)
        headingChannel = EventChannel(binding.binaryMessenger, "flutter_cell_signal_info/heading")
        heading = HeadingReader(context)
        headingChannel.setStreamHandler(heading)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        headingChannel.setStreamHandler(null)
        // Nobody cancels the stream when the engine goes away, and the sensor would run on.
        heading.onCancel(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "checkAccess" -> result.success(access.toMap())
                "getCellularInfo" -> cells.read(result)
                "getWifiInfo" -> result.success(wifi.read())
                else -> result.notImplemented()
            }
        } catch (e: SecurityException) {
            result.error("PERMISSION_DENIED", e.message, null)
        } catch (e: RuntimeException) {
            result.error("READ_FAILED", e.toString(), null)
        }
    }
}
