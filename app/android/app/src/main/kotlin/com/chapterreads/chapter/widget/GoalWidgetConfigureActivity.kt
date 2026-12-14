package com.chapterreads.chapter.widget

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.widget.ArrayAdapter
import android.widget.ListView
import com.chapterreads.chapter.R

/**
 * Asks which goal a Reading goal widget shows, when it's placed and (Android 12+) when it's
 * reconfigured. Lists the goals from the snapshot, so it works without opening Chapter. With
 * no goals yet the widget is placed at once, shows "Set a reading goal", and takes the first
 * goal set later.
 */
class GoalWidgetConfigureActivity : Activity() {

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    // Backing out leaves no widget behind.
    setResult(RESULT_CANCELED)
    val widgetId =
        intent?.extras?.getInt(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
            ?: AppWidgetManager.INVALID_APPWIDGET_ID
    if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
      finish()
      return
    }
    setTitle(R.string.widget_goal_choose_title)

    val snapshot = WidgetSnapshot.load(this)
    val goals = snapshot?.goals.orEmpty()
    fun done() {
      GoalWidget.render(this, AppWidgetManager.getInstance(this), widgetId, WidgetSnapshot.load(this))
      setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
      finish()
    }
    if (goals.isEmpty()) {
      done()
      return
    }

    val current = GoalWidget.chosenGoal(this, widgetId)
    val list = ListView(this)
    list.choiceMode = ListView.CHOICE_MODE_SINGLE
    list.adapter =
        ArrayAdapter(
            this,
            android.R.layout.simple_list_item_single_choice,
            goals.map { "${it.value}\n${it.period}" },
        )
    goals.indexOfFirst { it.id == current }.takeIf { it >= 0 }?.let { list.setItemChecked(it, true) }
    list.setOnItemClickListener { _, _, position, _ ->
      GoalWidget.choose(this, widgetId, goals[position].id)
      done()
    }
    setContentView(list)
  }
}
