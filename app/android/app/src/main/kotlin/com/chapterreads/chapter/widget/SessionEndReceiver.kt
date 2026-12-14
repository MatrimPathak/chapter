package com.chapterreads.chapter.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent

/**
 * Redraws the widgets when a running session reaches its planned end, so the timer turns
 * into "Session ended" without Chapter (HW4). The countdown itself needs no alarm: it
 * ticks on its own. Inexact (Chapter has no exact-alarm permission), so the widget may
 * reach zero a little before it redraws; the widget also shows ended for any running
 * session past its end whenever it draws.
 *
 * A reboot or an app update clears every alarm, so it also listens for those: it sets
 * the session-end alarm again from the stored snapshot and redraws every widget, which
 * also sets the Goals midnight alarm again (GoalWidget, GoalsWidget).
 */
class SessionEndReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent) {
    if (intent.action in rearmActions) {
      schedule(context, WidgetSnapshot.load(context)?.session)
      GoalsMidnightReceiver.redraw(context)
    }
    val manager = AppWidgetManager.getInstance(context)
    for (cls in listOf(ContinueReadingWidget::class.java, HomeCardWidget::class.java)) {
      val ids = manager.getAppWidgetIds(ComponentName(context, cls))
      if (ids.isEmpty()) continue
      context.sendBroadcast(
          Intent(context, cls)
              .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
              .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
      )
    }
  }

  companion object {
    private val rearmActions =
        setOf(Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED)

    /** Sets the alarm for [session]'s end when it's running, and clears it otherwise. */
    fun schedule(context: Context, session: WidgetSession?) {
      val alarms = context.getSystemService(AlarmManager::class.java) ?: return
      val pending =
          PendingIntent.getBroadcast(
              context,
              0,
              Intent(context, SessionEndReceiver::class.java),
              PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
          )
      val end = session?.endsAtMs
      if (session?.state != "running" || end == null || end <= System.currentTimeMillis()) {
        alarms.cancel(pending)
        return
      }
      alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, end, pending)
    }
  }
}
