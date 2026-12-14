package com.chapterreads.chapter

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodChannel

/**
 * Registers the `chapter/focus` channel on every Flutter engine: the app's, and the background
 * engine that runs home screen widget actions (docs/10 §3.2), which has no activity.
 */
class FocusModePlugin : FlutterPlugin, ActivityAware {
    private var channel: MethodChannel? = null
    private var handler: FocusModeChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val focus = FocusModeChannel(binding.applicationContext)
        handler = focus
        channel = MethodChannel(binding.binaryMessenger, "chapter/focus").also {
            it.setMethodCallHandler(focus)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        handler = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        handler?.activity = binding.activity
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        handler?.activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        handler?.activity = null
    }

    override fun onDetachedFromActivity() {
        handler?.activity = null
    }
}
