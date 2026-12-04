package com.markosyan.zx_camera_example

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    // Diagnostics keep the screen on while they run, and free memory before each run.
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zx_camera_example/screen")
      .setMethodCallHandler { call, result ->
        if (call.method == "keepOn") {
          if (call.arguments == true) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
          } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
          }
          result.success(null)
        } else if (call.method == "trim") {
          // Before each run: the Java heap gives back what the last run left.
          Runtime.getRuntime().gc()
          result.success(null)
        } else {
          result.notImplemented()
        }
      }
  }
}
