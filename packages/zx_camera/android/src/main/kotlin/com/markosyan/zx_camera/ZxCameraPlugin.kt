package com.markosyan.zx_camera

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding

/** The cameras of Android. */
class ZxCameraPlugin : FlutterPlugin, ActivityAware {
    private var host: CameraHost? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val events = CameraEvents(ZxCameraFlutterApi(binding.binaryMessenger))
        host = CameraHost(binding.applicationContext, binding.textureRegistry, events).also {
            ZxCameraHostApi.setUp(binding.binaryMessenger, it)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        ZxCameraHostApi.setUp(binding.binaryMessenger, null)
        host?.detach()
        host = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        host?.permission?.attach(binding)
    }

    override fun onDetachedFromActivity() {
        host?.permission?.detach()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()
}
