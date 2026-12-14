package com.chapterreads.chapter.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import com.chapterreads.chapter.R
import es.antonborri.home_widget.HomeWidgetProvider
import kotlin.math.roundToInt

/**
 * Reading goals (docs/10 §11.1, HW7): the goals Home shows, daily first, each with the Goals
 * screen's value line, its percentage, its period or streak and a bar. As many whole rows as
 * fit the height. A tap opens Goals.
 */
class GoalsWidget : HomeWidgetProvider() {

  override fun onUpdate(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetIds: IntArray,
      widgetData: SharedPreferences,
  ) {
    val snapshot = WidgetSnapshot.load(widgetData)
    for (id in appWidgetIds) render(context, appWidgetManager, id, snapshot)
  }

  override fun onAppWidgetOptionsChanged(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetId: Int,
      newOptions: Bundle,
  ) {
    render(context, appWidgetManager, appWidgetId, WidgetSnapshot.load(context))
  }

  override fun onDisabled(context: Context) {
    super.onDisabled(context)
    GoalsMidnightReceiver.cancelIfUnused(context)
  }

  private class Row(val root: Int, val value: Int, val percent: Int, val period: Int, val bar: Int)

  companion object {
    const val MAX_ROWS = 5

    // widget_goals, in dp, as measured on the S23: the padding and header take about 58,
    // and each row about 50 (10 above it, its value line, period line and bar).
    private const val CHROME_DP = 58f
    private const val ROW_DP = 50f

    /** How many whole rows fit a widget [heightDp] tall. */
    fun rows(heightDp: Float): Int = ((heightDp - CHROME_DP) / ROW_DP).toInt().coerceIn(1, MAX_ROWS)

    private fun rowIds(context: Context): List<Row> {
      fun id(name: String) = context.resources.getIdentifier(name, "id", context.packageName)
      return (0 until MAX_ROWS).map { n ->
        Row(id("goal$n"), id("goal${n}_value"), id("goal${n}_percent"), id("goal${n}_period"), id("goal${n}_bar"))
      }
    }

    fun render(context: Context, manager: AppWidgetManager, id: Int, snapshot: WidgetSnapshot?) {
      val (_, h) = GoalsMidnightReceiver.size(manager, id, 300f to 180f)
      manager.updateAppWidget(id, build(context, h, snapshot))
      GoalsMidnightReceiver.schedule(context)
    }

    private fun build(context: Context, heightDp: Float, snapshot: WidgetSnapshot?): RemoteViews {
      val views = RemoteViews(context.packageName, R.layout.widget_goals)
      val palette = WidgetPalette.BASE
      WidgetDraw.cardLayers(context, views, palette, null)
      WidgetDraw.header(
          context,
          views,
          palette,
          R.drawable.ic_widget_goal,
          context.getString(R.string.widget_goals_name),
          null,
          context.getString(R.string.widget_goals_view),
      )
      val rows = rowIds(context)
      if (snapshot == null) {
        message(context, views, palette, rows, context.getString(R.string.widget_signed_out_body))
        views.setOnClickPendingIntent(R.id.widget_root, WidgetLinks.open(context, null))
        return views
      }
      views.setOnClickPendingIntent(R.id.widget_root, WidgetLinks.open(context, WidgetLinks.goals))
      val today = WidgetGoal.today()
      val shown = snapshot.goals.mapNotNull { it.shownOn(today, snapshot.goalsDay) }
      if (shown.isEmpty()) {
        message(context, views, palette, rows, context.getString(R.string.widget_goals_empty))
        return views
      }
      views.setViewVisibility(R.id.goals_message, View.GONE)
      val fit = rows(heightDp)
      rows.forEachIndexed { i, row ->
        val goal = shown.getOrNull(i)
        if (goal == null || i >= fit) {
          views.setViewVisibility(row.root, View.GONE)
          return@forEachIndexed
        }
        views.setViewVisibility(row.root, View.VISIBLE)
        views.setTextViewText(row.value, goal.value)
        views.textColor(context, row.value, palette) { it.ink }
        views.setTextViewText(
            row.percent,
            context.getString(R.string.widget_goal_percent, (goal.fraction * 100).roundToInt()),
        )
        views.textColor(context, row.percent, palette) { it.inkMuted }
        WidgetDraw.setText(views, row.period, goal.period)
        views.textColor(context, row.period, palette) { it.inkMuted }
        views.setProgressBar(row.bar, 1000, (goal.fraction * 1000).roundToInt(), false)
        views.progressColors(row.bar, palette)
        views.setContentDescription(row.root, "${goal.value}, ${goal.period}")
      }
      return views
    }

    private fun message(
        context: Context,
        views: RemoteViews,
        palette: WidgetPalette,
        rows: List<Row>,
        text: String,
    ) {
      for (row in rows) views.setViewVisibility(row.root, View.GONE)
      views.setViewVisibility(R.id.goals_message, View.VISIBLE)
      views.setTextViewText(R.id.goals_message, text)
      views.textColor(context, R.id.goals_message, palette) { it.inkMuted }
    }
  }
}
