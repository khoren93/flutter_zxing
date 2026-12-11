package com.markosyan.zxscanner

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

/// A fragment activity: the History lock's fingerprint prompt (local_auth)
/// needs one.
class MainActivity : FlutterFragmentActivity() {
  /// The system's screens for the app's actions (lib/platform/system_actions.dart).
  private var system: SystemChannel? = null

  /// Pictures and PDFs shared to the app or opened with it, until Dart takes them.
  private val shared = SharedFiles(this)

  override fun onCreate(savedInstanceState: Bundle?) {
    calm(intent)
    // A restored activity's share was read before.
    if (savedInstanceState == null) shared.add(intent)
    super.onCreate(savedInstanceState)
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    system = SystemChannel(this, flutterEngine.dartExecutor.binaryMessenger, shared)
  }

  // A share starts on the page that reads it.
  override fun getInitialRoute(): String? =
    if (shared.isShare(intent)) SharedFiles.LINK else super.getInitialRoute()

  // A file opened with the app is not a link; the share's link stands for it.
  override fun shouldHandleDeeplinking(): Boolean =
    !shared.isShare(intent) && super.shouldHandleDeeplinking()

  override fun onNewIntent(intent: Intent) {
    calm(intent)
    // Flutter asks shouldHandleDeeplinking() about the new intent, so it is the current one.
    setIntent(intent)
    super.onNewIntent(intent)
    if (shared.add(intent)) {
      flutterEngine?.navigationChannel?.pushRouteInformation(SharedFiles.LINK)
    }
  }

  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    super.onActivityResult(requestCode, resultCode, data)
    system?.onActivityResult(requestCode, resultCode, data)
  }

  /// A web page can open the app's links, but not start what a link asks
  /// for: a link from a browser (CATEGORY_BROWSABLE) to an action of Scan,
  /// such as zxscanner://scan/paste or zxscanner://scan/photo, only opens
  /// Scan. The app's shortcuts, widgets and other apps are not browsers.
  private fun calm(intent: Intent?) {
    val link = intent?.data ?: return
    if (intent.action != Intent.ACTION_VIEW ||
      !intent.hasCategory(Intent.CATEGORY_BROWSABLE) ||
      link.scheme?.lowercase() != "zxscanner" ||
      link.host?.lowercase() != "scan" ||
      link.pathSegments.none { it.isNotEmpty() }
    ) return
    intent.data = Uri.parse("zxscanner://scan")
  }
}
