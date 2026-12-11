package com.markosyan.zxscanner.widgets

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.BaseAdapter
import android.widget.ImageView
import android.widget.ListView
import android.widget.TextView
import com.markosyan.zxscanner.R

/**
 * Picks which of My codes a My code widget shows: from the snapshot the app
 * wrote, so it opens without starting Flutter.
 */
class MyCodeConfigureActivity : Activity() {
  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    val widgetId = intent?.extras?.getInt(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
      ?: AppWidgetManager.INVALID_APPWIDGET_ID
    if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
      finish()
      return
    }
    val done = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
    // Back keeps the widget, with the first of My codes.
    setResult(RESULT_OK, done)
    setContentView(R.layout.widget_configure)
    val codes = WidgetStore.read(this).mine
    val list = findViewById<ListView>(R.id.widget_list)
    list.emptyView = findViewById(R.id.widget_empty)
    list.adapter = Codes(codes)
    list.setOnItemClickListener { _, _, position, _ ->
      WidgetStore.choose(this, widgetId, codes[position].id)
      val manager = AppWidgetManager.getInstance(this)
      MyCodeWidget().onUpdate(this, manager, intArrayOf(widgetId))
      finish()
    }
  }

  private inner class Codes(private val codes: List<WidgetCode>) : BaseAdapter() {
    override fun getCount() = codes.size

    override fun getItem(position: Int) = codes[position]

    override fun getItemId(position: Int) = position.toLong()

    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
      val row = convertView ?: LayoutInflater.from(parent.context).inflate(R.layout.widget_row, parent, false)
      val code = codes[position]
      row.findViewById<TextView>(R.id.widget_title).text = code.title
      row.findViewById<TextView>(R.id.widget_subtitle).text = code.subtitle
      val thumb = row.findViewById<ImageView>(R.id.widget_thumb)
      val picture = WidgetStore.picture(code.image, THUMB_SIDE)
      if (picture != null) thumb.setImageBitmap(picture) else thumb.setImageResource(R.drawable.ic_widget_qr)
      return row
    }
  }

  private companion object {
    const val THUMB_SIDE = 128
  }
}
