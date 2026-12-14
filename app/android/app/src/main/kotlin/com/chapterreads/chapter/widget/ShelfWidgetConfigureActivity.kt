package com.chapterreads.chapter.widget

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.widget.ArrayAdapter
import android.widget.ListView
import android.widget.TextView
import com.chapterreads.chapter.R

/**
 * Asks which shelf a Shelf widget shows, when it's placed and (Android 12+) when it's
 * reconfigured. Lists the shelves from the snapshot, so it works without opening Chapter.
 */
class ShelfWidgetConfigureActivity : Activity() {

  private var widgetId = AppWidgetManager.INVALID_APPWIDGET_ID

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    // Backing out leaves no widget behind.
    setResult(RESULT_CANCELED)
    widgetId =
        intent?.extras?.getInt(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
            ?: AppWidgetManager.INVALID_APPWIDGET_ID
    if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
      finish()
      return
    }
    setTitle(R.string.widget_shelf_choose_title)

    val shelves = WidgetSnapshot.load(this)?.shelves.orEmpty()
    if (shelves.isEmpty()) {
      val pad = (24 * resources.displayMetrics.density).toInt()
      setContentView(
          TextView(this).apply {
            setText(R.string.widget_shelf_choose_empty)
            setPadding(pad, pad, pad, pad)
          }
      )
      return
    }

    val current = ShelfWidget.chosenShelf(this, widgetId)
    val list = ListView(this)
    list.choiceMode = ListView.CHOICE_MODE_SINGLE
    list.adapter =
        ArrayAdapter(
            this,
            android.R.layout.simple_list_item_single_choice,
            shelves.map { "${it.name}  ·  ${it.total}" },
        )
    shelves.indexOfFirst { it.id == current }.takeIf { it >= 0 }?.let { list.setItemChecked(it, true) }
    list.setOnItemClickListener { _, _, position, _ ->
      ShelfWidget.choose(this, widgetId, shelves[position].id)
      ShelfWidget.render(this, AppWidgetManager.getInstance(this), widgetId, WidgetSnapshot.load(this))
      setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
      finish()
    }
    setContentView(list)
  }
}
