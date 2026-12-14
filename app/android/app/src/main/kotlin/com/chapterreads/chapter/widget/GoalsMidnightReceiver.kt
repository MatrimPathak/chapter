package com.chapterreads.chapter.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import java.time.LocalDate
import java.time.ZoneId

/**
 * Redraws the Goals widgets when the day changes, so a daily goal starts the new day at
 * nothing without Chapter (docs/10 §11.4): at the next local midnight, and at once when
 * the time or time zone is changed. Inexact (Chapter has no exact-alarm permission), so
 * the redraw can be a few minutes late; any draw after midnight already shows the new day.
 */
class GoalsMidnightReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent) {
    redraw(context)
  }

  companion object {
    private val widgets = listOf(GoalWidget::class.java, GoalsWidget::class.java)

    /** Asks every placed Goals widget to draw again. */
    fun redraw(context: Context) {
      val manager = AppWidgetManager.getInstance(context)
      for (cls in widgets) {
        val ids = manager.getAppWidgetIds(ComponentName(context, cls))
        if (ids.isEmpty()) continue
        context.sendBroadcast(
            Intent(context, cls)
                .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        )
      }
    }

    private fun pending(context: Context): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, GoalsMidnightReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    /** Sets the alarm for just after the next local midnight (each draw sets it again). */
    fun schedule(context: Context) {
      val alarms = context.getSystemService(AlarmManager::class.java) ?: return
      val zone = ZoneId.systemDefault()
      val midnight = LocalDate.now(zone).plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()
      alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, midnight + 1_000L, pending(context))
    }

    /** Clears the alarm once no Goals widget is left. */
    fun cancelIfUnused(context: Context) {
      val manager = AppWidgetManager.getInstance(context)
      if (widgets.any { manager.getAppWidgetIds(ComponentName(context, it)).isNotEmpty() }) return
      context.getSystemService(AlarmManager::class.java)?.cancel(pending(context))
    }

    /**
     * A widget's size as drawn, in dp (portrait: its width and full height). One UI reports
     * the cell's size and draws the widget smaller, by its `hsResizeRatio` (0.83 on the S23:
     * 233 dp reported, about 193 dp drawn), so that ratio is applied when the launcher gives it.
     */
    fun size(manager: AppWidgetManager, id: Int, fallback: Pair<Float, Float>): Pair<Float, Float> {
      val options = manager.getAppWidgetOptions(id)
      val w = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
      val h = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
      if (w <= 0 || h <= 0) return fallback
      val ratio = options.getFloat("hsResizeRatio", 1f).takeIf { it > 0f && it <= 1f } ?: 1f
      return w * ratio to h * ratio
    }
  }
}
