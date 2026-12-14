package com.chapterreads.chapter.widget

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.chapterreads.chapter.MainActivity
import es.antonborri.home_widget.HomeWidgetBackgroundReceiver
import es.antonborri.home_widget.HomeWidgetLaunchIntent

/**
 * A tap on a list row (see [WidgetLinks.rowTemplate]). `chapter-widget://` actions go to
 * home_widget's background receiver, which runs them in Chapter's background engine;
 * `chapter://` links open Chapter there, as [WidgetLinks.open] does. Anything else is
 * dropped. Not exported: only Chapter's own pending intents reach it.
 */
class WidgetClickReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent) {
    val uri = intent.data ?: return
    when (uri.scheme) {
      "chapter-widget" ->
          HomeWidgetBackgroundReceiver()
              .onReceive(
                  context,
                  Intent(context, HomeWidgetBackgroundReceiver::class.java)
                      .setAction(BACKGROUND_ACTION)
                      .setData(uri),
              )
      "chapter" ->
          context.startActivity(
              Intent(context, MainActivity::class.java)
                  .setAction(HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION)
                  .setData(uri)
                  .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
          )
    }
  }

  private companion object {
    /** home_widget's (private) `HOME_WIDGET_BACKGROUND_ACTION`. */
    const val BACKGROUND_ACTION = "es.antonborri.home_widget.action.BACKGROUND"
  }
}
