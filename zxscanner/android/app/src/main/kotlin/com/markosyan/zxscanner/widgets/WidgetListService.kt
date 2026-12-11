package com.markosyan.zxscanner.widgets

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.text.format.DateFormat
import android.text.format.DateUtils
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import com.markosyan.zxscanner.R
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * The rows of My codes and Recent. A service rather than a fixed number of
 * rows, so the list follows the widget's size and scrolls.
 */
@Suppress("DEPRECATION")
class WidgetListService : RemoteViewsService() {
  override fun onGetViewFactory(intent: Intent): RemoteViewsFactory =
    Rows(applicationContext, intent.getStringExtra(LIST) ?: MINE)

  private class Rows(private val context: Context, private val list: String) : RemoteViewsFactory {
    private var codes: List<WidgetCode> = emptyList()

    override fun onCreate() {}

    override fun onDataSetChanged() {
      val snapshot = WidgetStore.read(context)
      codes = if (list == RECENT) snapshot.recent else snapshot.mine
    }

    override fun onDestroy() {}

    override fun getCount() = codes.size

    override fun getViewAt(position: Int): RemoteViews {
      val views = RemoteViews(context.packageName, R.layout.widget_row)
      val code = codes.getOrNull(position) ?: return views
      views.setTextViewText(R.id.widget_title, code.title)
      views.setTextViewText(R.id.widget_subtitle, code.subtitle)
      val picture = WidgetStore.picture(code.image, THUMB_SIDE)
      if (picture != null) {
        views.setImageViewBitmap(R.id.widget_thumb, picture)
      } else {
        views.setImageViewResource(R.id.widget_thumb, R.drawable.ic_widget_qr)
      }
      val time = code.time
      views.setTextViewText(R.id.widget_time, if (time != null) shortTime(context, time) else "")
      views.setViewVisibility(R.id.widget_time, if (time != null) View.VISIBLE else View.GONE)
      val link = if (list == RECENT) "zxscanner://result/${code.id}" else "zxscanner://mine/${code.id}"
      views.setOnClickFillInIntent(R.id.widget_row, Intent().setData(Uri.parse(link)))
      return views
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount() = 1

    override fun getItemId(position: Int) = codes.getOrNull(position)?.id?.hashCode()?.toLong() ?: position.toLong()

    override fun hasStableIds() = true
  }

  companion object {
    const val LIST = "list"
    const val MINE = "mine"
    const val RECENT = "recent"

    /** Twice the 40 dp the row shows, about the density of most phones. */
    private const val THUMB_SIDE = 128

    /** As History writes it: the time today, "Yesterday", the weekday, the date. */
    fun shortTime(context: Context, ms: Long): String {
      val now = Calendar.getInstance()
      val then = Calendar.getInstance().apply { timeInMillis = ms }
      fun day(c: Calendar) = c.get(Calendar.YEAR) * 1000 + c.get(Calendar.DAY_OF_YEAR)
      val yesterday = (now.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, -1) }
      val weekAgo = (now.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, -6) }
      return when {
        day(then) == day(now) -> DateFormat.getTimeFormat(context).format(Date(ms))
        day(then) == day(yesterday) -> context.getString(R.string.widget_yesterday)
        day(then) >= day(weekAgo) && then.before(now) ->
          SimpleDateFormat("EEE", Locale.getDefault()).format(Date(ms))
        else -> DateUtils.formatDateTime(
          context,
          ms,
          DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_ABBREV_MONTH or
            (if (then.get(Calendar.YEAR) == now.get(Calendar.YEAR)) DateUtils.FORMAT_NO_YEAR else DateUtils.FORMAT_SHOW_YEAR),
        )
      }
    }
  }
}
