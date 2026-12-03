package com.markosyan.zx_camera

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** ZxCameraPlugin */
class ZxCameraPlugin :
    FlutterPlugin,
    ZxCameraPluginApi {
    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        ZxCameraPluginApi.setUp(flutterPluginBinding.binaryMessenger, this)
    }

    override fun getPlatformVersion(): String = "Android ${android.os.Build.VERSION.RELEASE}"

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        ZxCameraPluginApi.setUp(binding.binaryMessenger, null)
    }
}
