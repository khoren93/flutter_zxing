package com.markosyan.zxscanner.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import com.markosyan.zxscanner.MainActivity
import com.markosyan.zxscanner.R

/*
 * The home-screen widgets (board ZxsOsWidgetsAndroid), in plain RemoteViews:
 * no Compose or Glance in the build, and the system's own colours through
 * resources (values-v31). Each opens the app on a zxscanner:// link, which
 * the router reads (lib/app/entry_links.dart).
 */

/** Opens the app on [link], as the launcher shortcuts and the tile do. */
internal fun openLink(context: Context, link: String): PendingIntent =
  PendingIntent.getActivity(
    context,
    0,
    Intent(Intent.ACTION_VIEW, Uri.parse(link), context, MainActivity::class.java)
      .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
  )

/** The intent each row of a list fills with its link; mutable so it can. */
internal fun rowTemplate(context: Context, widgetId: Int): PendingIntent =
  PendingIntent.getActivity(
    context,
    widgetId,
    Intent(Intent.ACTION_VIEW, null, context, MainActivity::class.java)
      .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
    (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0) or
      PendingIntent.FLAG_UPDATE_CURRENT,
  )

/** A widget drawn the same way on every update. */
abstract class HomeWidget : AppWidgetProvider() {
  abstract fun views(context: Context, widgetId: Int, snapshot: WidgetSnapshot): RemoteViews

  override fun onUpdate(context: Context, manager: AppWidgetManager, widgetIds: IntArray) {
    val snapshot = WidgetStore.read(context)
    for (id in widgetIds) manager.updateAppWidget(id, views(context, id, snapshot))
  }
}

/** Scan bar, 4 × 1: the bar opens the camera; its buttons a photo or the clipboard. */
class ScanBarWidget : HomeWidget() {
  override fun views(context: Context, widgetId: Int, snapshot: WidgetSnapshot) =
    RemoteViews(context.packageName, R.layout.widget_scan_bar).apply {
      setOnClickPendingIntent(R.id.widget_scan, openLink(context, "zxscanner://scan"))
      setOnClickPendingIntent(R.id.widget_photo, openLink(context, "zxscanner://scan/photo"))
      setOnClickPendingIntent(R.id.widget_paste, openLink(context, "zxscanner://scan/paste"))
    }
}

/** Scan, 2 × 2: opens the camera. */
class ScanWidget : HomeWidget() {
  override fun views(context: Context, widgetId: Int, snapshot: WidgetSnapshot) =
    RemoteViews(context.packageName, R.layout.widget_scan).apply {
      setOnClickPendingIntent(android.R.id.background, openLink(context, "zxscanner://scan"))
    }
}

/**
 * My code, 2 × 2: one of My codes, large enough to scan from the screen.
 * My codes are not History, so the History lock does not hide them (as in
 * the app, where they open without it).
 */
class MyCodeWidget : HomeWidget() {
  override fun views(context: Context, widgetId: Int, snapshot: WidgetSnapshot): RemoteViews {
    val views = RemoteViews(context.packageName, R.layout.widget_my_code)
    val chosen = WidgetStore.chosen(context, widgetId)
    // A removed code gives way to the first one.
    val code = snapshot.mine.firstOrNull { it.id == chosen } ?: snapshot.mine.firstOrNull()
    if (code == null) {
      views.setViewVisibility(R.id.widget_code, View.GONE)
      views.setViewVisibility(R.id.widget_title, View.GONE)
      views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
      views.setOnClickPendingIntent(android.R.id.background, openLink(context, "zxscanner://mine"))
      return views
    }
    val picture = WidgetStore.picture(code.image, CODE_SIDE)
    if (picture != null) {
      views.setImageViewBitmap(R.id.widget_code, picture)
    } else {
      views.setImageViewResource(R.id.widget_code, R.drawable.ic_widget_qr)
    }
    views.setContentDescription(R.id.widget_code, listOf(code.title, code.subtitle).filter { it.isNotEmpty() }.joinToString(", "))
    views.setTextViewText(R.id.widget_title, code.title)
    views.setOnClickPendingIntent(android.R.id.background, openLink(context, "zxscanner://mine/${code.id}"))
    return views
  }

  override fun onDeleted(context: Context, widgetIds: IntArray) {
    WidgetStore.forget(context, widgetIds)
  }

  private companion object {
    /** Sharp on a large widget, light enough for the launcher's memory. */
    const val CODE_SIDE = 640
  }
}

/** A list of codes, filled by [WidgetListService]. */
abstract class ListWidget : HomeWidget() {
  abstract val list: String

  override fun onUpdate(context: Context, manager: AppWidgetManager, widgetIds: IntArray) {
    super.onUpdate(context, manager, widgetIds)
    // The rows are read again: a time may have become "Yesterday".
    @Suppress("DEPRECATION")
    manager.notifyAppWidgetViewDataChanged(widgetIds, R.id.widget_list)
  }

  @Suppress("DEPRECATION")
  protected fun listViews(context: Context, widgetId: Int, emptyView: Int): RemoteViews =
    RemoteViews(context.packageName, R.layout.widget_list).apply {
      val service = Intent(context, WidgetListService::class.java)
        .putExtra(WidgetListService.LIST, list)
        .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
      // One adapter a widget: the system tells intents apart by their data.
      service.data = Uri.parse(service.toUri(Intent.URI_INTENT_SCHEME))
      setRemoteAdapter(R.id.widget_list, service)
      // The list shows [emptyView] by itself while it has no rows.
      setEmptyView(R.id.widget_list, emptyView)
      setPendingIntentTemplate(R.id.widget_list, rowTemplate(context, widgetId))
    }
}

/** My codes, 4 × 2: their titles; a tap shows one full screen. */
class MyCodesWidget : ListWidget() {
  override val list = WidgetListService.MINE

  override fun views(context: Context, widgetId: Int, snapshot: WidgetSnapshot) =
    listViews(context, widgetId, R.id.widget_empty).apply {
      setTextViewText(R.id.widget_heading, context.getString(R.string.widget_my_codes_label))
      setTextViewText(R.id.widget_empty, context.getString(R.string.widget_mine_empty))
      setOnClickPendingIntent(R.id.widget_heading, openLink(context, "zxscanner://mine"))
      setOnClickPendingIntent(R.id.widget_empty, openLink(context, "zxscanner://mine"))
    }
}

/**
 * Recent, 4 × 3: the newest entries of History and a Scan button. While
 * History has its lock on, the app sends none, and a lock shows instead.
 */
class RecentWidget : ListWidget() {
  override val list = WidgetListService.RECENT

  override fun views(context: Context, widgetId: Int, snapshot: WidgetSnapshot) =
    // Locked, the app sends no rows, so the list shows the lock in their place.
    listViews(context, widgetId, if (snapshot.historyLocked) R.id.widget_locked else R.id.widget_empty).apply {
      setTextViewText(R.id.widget_heading, context.getString(R.string.widget_recent_label))
      setTextViewText(R.id.widget_empty, context.getString(R.string.widget_recent_empty))
      setViewVisibility(R.id.widget_scan, View.VISIBLE)
      setViewVisibility(if (snapshot.historyLocked) R.id.widget_empty else R.id.widget_locked, View.GONE)
      setOnClickPendingIntent(R.id.widget_scan, openLink(context, "zxscanner://scan"))
      setOnClickPendingIntent(R.id.widget_heading, openLink(context, "zxscanner://history"))
      setOnClickPendingIntent(R.id.widget_empty, openLink(context, "zxscanner://scan"))
      // History asks for the fingerprint or face itself.
      setOnClickPendingIntent(R.id.widget_locked, openLink(context, "zxscanner://history"))
    }
}

/** Redraws the widgets that show the app's data, after the app wrote it. */
object WidgetUpdates {
  fun all(context: Context) {
    val manager = AppWidgetManager.getInstance(context)
    for (widget in listOf(MyCodeWidget(), MyCodesWidget(), RecentWidget())) {
      val ids = manager.getAppWidgetIds(ComponentName(context, widget.javaClass))
      if (ids.isNotEmpty()) widget.onUpdate(context, manager, ids)
    }
  }
}
