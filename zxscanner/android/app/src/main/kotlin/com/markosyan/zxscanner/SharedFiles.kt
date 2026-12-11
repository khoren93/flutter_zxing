package com.markosyan.zxscanner

import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID
import java.util.concurrent.Executors

/**
 * Pictures and PDFs another app shares to ZXScanner (`ACTION_SEND`,
 * `ACTION_SEND_MULTIPLE`) or opens with it (`ACTION_VIEW`). The content
 * URIs are kept until the Dart side asks (`takeShared` over
 * `zxscanner/system`, lib/platform/shared_files.dart); then each is copied
 * into the cache, because the grant to read it ends with the activity, and
 * the paths are handed over. Dart deletes each copy once read.
 */
class SharedFiles(private val context: Context) {
  private val pending = mutableListOf<Uri>()
  private val main = Handler(Looper.getMainLooper())
  private val background = Executors.newSingleThreadExecutor()

  /** Keeps the files of [intent]; whether it was a share at all. */
  fun add(intent: Intent?): Boolean {
    if (!isShare(intent)) return false
    pending.addAll(urisOf(intent!!))
    return true
  }

  /** Whether [intent] shares pictures or PDFs or opens one. */
  fun isShare(intent: Intent?): Boolean {
    intent ?: return false
    return when (intent.action) {
      Intent.ACTION_SEND, Intent.ACTION_SEND_MULTIPLE -> urisOf(intent).isNotEmpty()
      Intent.ACTION_VIEW -> {
        val data = intent.data ?: return false
        (data.scheme == ContentResolver.SCHEME_CONTENT || data.scheme == ContentResolver.SCHEME_FILE) &&
          readable(intent.type ?: typeOf(data))
      }
      else -> false
    }
  }

  private fun typeOf(uri: Uri): String? = try {
    context.contentResolver.getType(uri)
  } catch (e: Exception) {
    null
  }

  /** The kept files as `{path, name, mime, temporary}`, each once. */
  fun take(result: MethodChannel.Result) {
    val uris = pending.toList()
    pending.clear()
    if (uris.isEmpty()) {
      result.success(emptyList<Any>())
      return
    }
    background.execute {
      val files = uris.take(MAX_FILES).mapNotNull { copy(it) }
      main.post { result.success(files) }
    }
  }

  private fun copy(uri: Uri): Map<String, Any?>? = try {
    val resolver = context.contentResolver
    val mime = resolver.getType(uri)
    val name = safeName(displayName(uri), mime)
    val dir = File(context.cacheDir, "shared/${UUID.randomUUID()}").apply { mkdirs() }
    val file = File(dir, name)
    val input = if (uri.scheme == ContentResolver.SCHEME_FILE) {
      // A path into the app's own folders is never another app's file.
      val path = File(uri.path ?: "").canonicalPath
      if (path.startsWith(File(context.applicationInfo.dataDir).canonicalPath)) null
      else File(path).inputStream()
    } else {
      resolver.openInputStream(uri)
    }
    input?.use { source -> file.outputStream().use { source.copyTo(it) } }
    if (input == null || file.length() == 0L) {
      dir.deleteRecursively()
      null
    } else {
      mapOf("path" to file.path, "name" to name, "mime" to mime, "temporary" to true)
    }
  } catch (e: Exception) {
    null
  }

  private fun displayName(uri: Uri): String? {
    if (uri.scheme == ContentResolver.SCHEME_FILE) return uri.lastPathSegment
    return try {
      context.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
        ?.use { cursor -> if (cursor.moveToFirst()) cursor.getString(0) else null }
    } catch (e: Exception) {
      null
    }
  }

  /** A plain file name with an extension, so the Dart side knows the kind. */
  private fun safeName(name: String?, mime: String?): String {
    val base = name?.substringAfterLast('/')?.replace(Regex("[\\\\:*?\"<>|\\u0000]"), "_")
      ?.takeIf { it.isNotBlank() && it != "." && it != ".." } ?: "Shared"
    if (base.contains('.')) return base
    val ext = mime?.let { MimeTypeMap.getSingleton().getExtensionFromMimeType(it) } ?: return base
    return "$base.$ext"
  }

  companion object {
    /** The link that opens the shared page (lib/app/entry_links.dart). */
    const val LINK = "zxscanner://shared"

    /** Enough for a stack of photos; more is a mistake. */
    private const val MAX_FILES = 50

    private fun readable(mime: String?): Boolean =
      mime != null && (mime.startsWith("image/") || mime == "application/pdf")

    private fun urisOf(intent: Intent): List<Uri> {
      val uris = mutableListOf<Uri>()
      when (intent.action) {
        Intent.ACTION_VIEW -> intent.data?.let { uris.add(it) }
        Intent.ACTION_SEND -> stream(intent)?.let { uris.add(it) }
        Intent.ACTION_SEND_MULTIPLE -> streams(intent)?.let { uris.addAll(it) }
      }
      // Some apps put the files only in the clip.
      if (uris.isEmpty() && intent.action != Intent.ACTION_VIEW) {
        val clip = intent.clipData
        if (clip != null) {
          for (i in 0 until clip.itemCount) clip.getItemAt(i).uri?.let { uris.add(it) }
        }
      }
      return uris
    }

    @Suppress("DEPRECATION")
    private fun stream(intent: Intent): Uri? =
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
      } else {
        intent.getParcelableExtra(Intent.EXTRA_STREAM)
      }

    @Suppress("DEPRECATION")
    private fun streams(intent: Intent): List<Uri>? =
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
      } else {
        intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM)
      }
  }
}
