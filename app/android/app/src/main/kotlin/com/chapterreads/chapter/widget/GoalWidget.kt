package com.chapterreads.chapter.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Bundle
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.chapterreads.chapter.R
import es.antonborri.home_widget.HomeWidgetProvider
import kotlin.math.roundToInt

/**
 * Reading goal (docs/10 §11.1, HW7): the goal the reader chose when placing it, as a ring
 * with its percentage, the Goals screen's value line ("18 of 30 pages today") and its period
 * or streak. The first goal in Home's order until one is chosen. A tap opens Goals.
 */
class GoalWidget : HomeWidgetProvider() {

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

  override fun onDeleted(context: Context, appWidgetIds: IntArray) {
    super.onDeleted(context, appWidgetIds)
    val edit = choices(context).edit()
    for (id in appWidgetIds) edit.remove(key(id))
    edit.apply()
  }

  override fun onDisabled(context: Context) {
    super.onDisabled(context)
    GoalsMidnightReceiver.cancelIfUnused(context)
  }

  companion object {
    // Which goal each placed widget shows: Chapter's own preferences, as the Shelf widget's.
    private const val PREFS = "chapter_widget_goals"

    private fun choices(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun key(id: Int) = "goal_$id"

    fun chosenGoal(context: Context, id: Int): String? = choices(context).getString(key(id), null)

    fun choose(context: Context, id: Int, goalId: String) {
      choices(context).edit().putString(key(id), goalId).apply()
    }

    fun render(context: Context, manager: AppWidgetManager, id: Int, snapshot: WidgetSnapshot?) {
      val (w, h) = GoalsMidnightReceiver.size(manager, id, 150f to 150f)
      manager.updateAppWidget(id, build(context, id, w, h, snapshot, chosenGoal(context, id)))
      GoalsMidnightReceiver.schedule(context)
    }

    private fun build(
        context: Context,
        id: Int,
        widthDp: Float,
        heightDp: Float,
        snapshot: WidgetSnapshot?,
        goalId: String?,
    ): RemoteViews {
      val views = RemoteViews(context.packageName, R.layout.widget_goal)
      val palette = WidgetPalette.BASE
      WidgetDraw.cardLayers(context, views, palette, null)
      val today = WidgetGoal.today()

      if (snapshot == null) {
        message(context, views, palette, context.getString(R.string.widget_signed_out_body))
        views.setOnClickPendingIntent(R.id.widget_root, WidgetLinks.open(context, null))
        return views
      }
      val goal =
          if (goalId != null) snapshot.goals.firstOrNull { it.id == goalId }
          else snapshot.goals.firstOrNull { it.shownOn(today, snapshot.goalsDay) != null }
      // A chosen goal that hasn't started yet shows its numbers as written (nothing yet).
      val shown =
          goal?.let {
            if (today < it.start) WidgetGoal.Shown(it.fraction, it.value, it.period)
            else it.shownOn(today, snapshot.goalsDay)
          }
      if (goal == null || shown == null) {
        // Chosen but gone (deleted, or ended and dropped by the app), or no goals at all.
        if (goalId != null) {
          message(context, views, palette, context.getString(R.string.widget_goal_removed))
          views.setOnClickPendingIntent(R.id.widget_root, configure(context, id))
        } else {
          message(context, views, palette, context.getString(R.string.widget_goals_empty))
          views.setOnClickPendingIntent(R.id.widget_root, WidgetLinks.open(context, WidgetLinks.goals))
        }
        return views
      }

      views.setViewVisibility(R.id.goal_message, View.GONE)
      views.setViewVisibility(R.id.goal_body, View.VISIBLE)
      // The ring takes what the two text lines leave, within reason.
      val ring = (minOf(widthDp - 28f, heightDp - 76f)).coerceIn(48f, 110f)
      views.setViewLayoutWidth(R.id.goal_ring_frame, ring, TypedValue.COMPLEX_UNIT_DIP)
      views.setViewLayoutHeight(R.id.goal_ring_frame, ring, TypedValue.COMPLEX_UNIT_DIP)
      WidgetDraw.ring(context, ring, null)?.let { views.setImageViewBitmap(R.id.goal_track, it) }
      WidgetDraw.ring(context, ring, shown.fraction)?.let { views.setImageViewBitmap(R.id.goal_arc, it) }
      views.fill(context, R.id.goal_track, palette) { it.muted }
      views.fill(context, R.id.goal_arc, palette) { it.accent }
      views.setTextViewText(
          R.id.goal_percent,
          context.getString(R.string.widget_goal_percent, (shown.fraction * 100).roundToInt()),
      )
      views.textColor(context, R.id.goal_percent, palette) { it.ink }
      views.setTextViewText(R.id.goal_value, shown.value)
      views.textColor(context, R.id.goal_value, palette) { it.ink }
      WidgetDraw.setText(views, R.id.goal_period, shown.period)
      views.textColor(context, R.id.goal_period, palette) { it.inkMuted }
      views.setContentDescription(R.id.widget_root, "${shown.value}, ${shown.period}")
      views.setOnClickPendingIntent(R.id.widget_root, WidgetLinks.open(context, WidgetLinks.goals))
      return views
    }

    private fun message(context: Context, views: RemoteViews, palette: WidgetPalette, text: String) {
      views.setViewVisibility(R.id.goal_body, View.GONE)
      views.setViewVisibility(R.id.goal_message, View.VISIBLE)
      views.setTextViewText(R.id.goal_message, text)
      views.textColor(context, R.id.goal_message, palette) { it.inkMuted }
    }

    /** Opens the goal picker for widget [id]. */
    private fun configure(context: Context, id: Int): PendingIntent {
      val intent =
          Intent(context, GoalWidgetConfigureActivity::class.java)
              .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
              .setData(Uri.parse("chapter-widget://goal-config/$id"))
              .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
      return PendingIntent.getActivity(
          context,
          id,
          intent,
          PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
      )
    }
  }
}
