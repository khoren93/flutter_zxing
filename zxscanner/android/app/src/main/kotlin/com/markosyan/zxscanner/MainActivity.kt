package com.markosyan.zxscanner

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
  /// The system's screens for the app's actions (lib/platform/system_actions.dart).
  private var system: SystemChannel? = null

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    system = SystemChannel(this, flutterEngine.dartExecutor.binaryMessenger)
  }

  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    super.onActivityResult(requestCode, resultCode, data)
    system?.onActivityResult(requestCode, resultCode, data)
  }
}
