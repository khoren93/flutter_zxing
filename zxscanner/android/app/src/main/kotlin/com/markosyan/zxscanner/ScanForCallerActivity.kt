package com.markosyan.zxscanner

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * ZXScanner as the scanner of another app, the way ZXing's Barcode Scanner
 * is: the app starts `com.google.zxing.client.android.SCAN` for a result
 * and gets `SCAN_RESULT`, `SCAN_RESULT_FORMAT` (`QR_CODE`, `EAN_13`…),
 * `SCAN_RESULT_BYTES` and more back, or `RESULT_CANCELED` after Back or
 * Close. It may ask for `SCAN_FORMATS` or a `SCAN_MODE`, a `PROMPT_MESSAGE`
 * and `SAVE_HISTORY`.
 *
 * The Dart side opens on its scanner page (`/caller/scan`,
 * lib/features/scan/caller_scan_page.dart) and talks over `zxscanner/caller`.
 */
class ScanForCallerActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Leaving any other way than with a code is a cancel.
        setResult(RESULT_CANCELED)
    }

    override fun getInitialRoute(): String = "/caller/scan"

    // The intent is a request to scan, not a link.
    override fun shouldHandleDeeplinking(): Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zxscanner/caller")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "request" -> result.success(request())
                    "reply" -> {
                        reply(call.arguments as? Map<*, *> ?: emptyMap<String, Any?>())
                        result.success(null)
                    }
                    "cancel" -> {
                        setResult(RESULT_CANCELED)
                        finish()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** What the other app asked for. */
    private fun request(): Map<String, Any?> =
        mapOf(
            "formats" to intent.getStringExtra(SCAN_FORMATS),
            "mode" to intent.getStringExtra(SCAN_MODE),
            "prompt" to intent.getStringExtra(PROMPT_MESSAGE),
            "saveHistory" to
                if (intent.hasExtra(SAVE_HISTORY)) intent.getBooleanExtra(SAVE_HISTORY, false) else null,
            "caller" to callerName(),
        )

    /** The asking app's name, as the launcher shows it. */
    private fun callerName(): String? {
        val pkg = callingActivity?.packageName ?: return null
        return try {
            packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
        } catch (e: Exception) {
            null
        }
    }

    /** Sends the code back as ZXing's scanner does and closes. */
    private fun reply(code: Map<*, *>) {
        val data =
            Intent(intent.action ?: SCAN).apply {
                addFlags(Intent.FLAG_ACTIVITY_CLEAR_WHEN_TASK_RESET)
                putExtra("SCAN_RESULT", code["text"] as? String ?: "")
                putExtra("SCAN_RESULT_FORMAT", code["format"] as? String ?: "")
                (code["bytes"] as? ByteArray)?.takeIf { it.isNotEmpty() }?.let {
                    putExtra("SCAN_RESULT_BYTES", it)
                }
                (code["orientation"] as? Int)?.let { putExtra("SCAN_RESULT_ORIENTATION", it) }
                (code["ecLevel"] as? String)?.let {
                    putExtra("SCAN_RESULT_ERROR_CORRECTION_LEVEL", it)
                }
            }
        setResult(RESULT_OK, data)
        finish()
    }

    private companion object {
        const val SCAN = "com.google.zxing.client.android.SCAN"
        const val SCAN_FORMATS = "SCAN_FORMATS"
        const val SCAN_MODE = "SCAN_MODE"
        const val PROMPT_MESSAGE = "PROMPT_MESSAGE"
        const val SAVE_HISTORY = "SAVE_HISTORY"
    }
}
