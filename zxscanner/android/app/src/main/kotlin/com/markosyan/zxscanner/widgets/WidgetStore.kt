package com.markosyan.zxscanner.widgets

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Handler
import android.os.Looper
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.concurrent.Executors

/** A code a widget shows, as the app last wrote it. */
data class WidgetCode(
  val id: String,
  val title: String,
  val subtitle: String,
  val format: String,
  /** The code drawn by the app, white behind; `null` where it cannot be drawn. */
  val image: File?,
  /** When it was scanned, in ms (Recent only). */
  val time: Long?,
)

/** What the widgets show: My codes, and Recent unless History is locked. */
data class WidgetSnapshot(
  val mine: List<WidgetCode>,
  val recent: List<WidgetCode>,
  val historyLocked: Boolean,
) {
  companion object {
    /** Before the app has run: nothing, and no History either. */
    val EMPTY = WidgetSnapshot(emptyList(), emptyList(), false)
  }
}

/**
 * The widgets' data in the app's own files: the app writes it from Dart
 * (lib/platform/home_widgets.dart) whenever My codes or History change, as
 * widgets cannot open the database. The pictures are PNGs drawn by Dart in
 * the code's own style: Kotlin has no encoder, and the codes look as in the app.
 */
object WidgetStore {
  private val background = Executors.newSingleThreadExecutor()
  private val main = Handler(Looper.getMainLooper())

  private fun dir(context: Context) = File(context.filesDir, "widgets").apply { mkdirs() }

  private fun snapshotFile(context: Context) = File(dir(context), "snapshot.json")

  private fun prefs(context: Context) =
    context.getSharedPreferences("zxscanner_widgets", Context.MODE_PRIVATE)

  /** Writes the snapshot the app sent (`updateWidgets`), then redraws the widgets. */
  fun save(context: Context, arguments: Any?, done: () -> Unit) {
    val app = context.applicationContext
    background.execute {
      try {
        write(app, arguments as? Map<*, *> ?: emptyMap<String, Any?>())
        // Off the main thread too: the pictures are decoded here.
        WidgetUpdates.all(app)
      } catch (e: Exception) {
        // The widgets keep what they had.
      }
      main.post { done() }
    }
  }

  private fun write(context: Context, snapshot: Map<*, *>) {
    val dir = dir(context)
    val keep = HashSet<String>()
    fun list(key: String): JSONArray {
      val out = JSONArray()
      for (item in snapshot[key] as? List<*> ?: emptyList<Any?>()) {
        val code = item as? Map<*, *> ?: continue
        val id = code["id"] as? String ?: continue
        val json = JSONObject()
          .put("id", id)
          .put("title", code["title"] as? String ?: "")
          .put("subtitle", code["subtitle"] as? String ?: "")
          .put("format", code["format"] as? String ?: "")
        (code["time"] as? Number)?.let { json.put("time", it.toLong()) }
        (code["image"] as? ByteArray)?.let { png ->
          val name = "${safe(id)}.png"
          if (keep.add(name)) writeAtomically(File(dir, name), png)
          json.put("image", name)
        }
        out.put(json)
      }
      return out
    }
    val json = JSONObject()
      .put("mine", list("mine"))
      .put("recent", list("recent"))
      .put("historyLocked", snapshot["historyLocked"] == true)
    writeAtomically(snapshotFile(context), json.toString().toByteArray())
    // Pictures of codes no longer shown, such as History once it is locked.
    dir.listFiles { f -> f.name.endsWith(".png") && f.name !in keep }?.forEach { it.delete() }
  }

  /** Readers never see half a file. */
  private fun writeAtomically(file: File, bytes: ByteArray) {
    val temp = File(file.parentFile, file.name + ".tmp")
    temp.writeBytes(bytes)
    if (!temp.renameTo(file)) {
      file.writeBytes(bytes)
      temp.delete()
    }
  }

  /** Ids are UUIDs; anything else must not leave the folder. */
  private fun safe(id: String) = id.replace(Regex("[^A-Za-z0-9_-]"), "_")

  fun read(context: Context): WidgetSnapshot {
    val file = snapshotFile(context)
    if (!file.exists()) return WidgetSnapshot.EMPTY
    return try {
      val json = JSONObject(file.readText())
      val dir = dir(context)
      fun list(key: String): List<WidgetCode> {
        val array = json.optJSONArray(key) ?: return emptyList()
        return (0 until array.length()).map { i ->
          val code = array.getJSONObject(i)
          WidgetCode(
            id = code.getString("id"),
            title = code.optString("title"),
            subtitle = code.optString("subtitle"),
            format = code.optString("format"),
            image = code.optString("image").takeIf { it.isNotEmpty() }?.let { File(dir, it) },
            time = if (code.has("time")) code.getLong("time") else null,
          )
        }
      }
      val locked = json.optBoolean("historyLocked")
      // Recent is never read while History is locked, even from an older file.
      WidgetSnapshot(list("mine"), if (locked) emptyList() else list("recent"), locked)
    } catch (e: Exception) {
      WidgetSnapshot.EMPTY
    }
  }

  /** The code [file] at most [side] pixels, small enough for a widget's memory. */
  fun picture(file: File?, side: Int): Bitmap? {
    if (file == null || !file.exists()) return null
    val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
    BitmapFactory.decodeFile(file.path, bounds)
    var sample = 1
    while (bounds.outWidth / (sample * 2) >= side && bounds.outHeight / (sample * 2) >= side) sample *= 2
    return BitmapFactory.decodeFile(file.path, BitmapFactory.Options().apply { inSampleSize = sample })
  }

  /** The code a My code widget shows; the first of My codes when none was picked. */
  fun chosen(context: Context, widgetId: Int): String? = prefs(context).getString("code_$widgetId", null)

  fun choose(context: Context, widgetId: Int, codeId: String) {
    prefs(context).edit().putString("code_$widgetId", codeId).apply()
  }

  fun forget(context: Context, widgetIds: IntArray) {
    val edit = prefs(context).edit()
    for (id in widgetIds) edit.remove("code_$id")
    edit.apply()
  }
}
