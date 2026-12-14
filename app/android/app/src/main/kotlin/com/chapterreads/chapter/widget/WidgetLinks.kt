package com.chapterreads.chapter.widget

import android.app.ActivityOptions
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import com.chapterreads.chapter.MainActivity
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent

/**
 * The `chapter://` links widgets open Chapter with. They must match Dart's `WidgetLink`
 * (`widget_link.dart`), which parses them and opens only these; anything else opens Home.
 */
object WidgetLinks {
  fun book(workId: String): Uri = Uri.parse("chapter://book/${Uri.encode(workId)}")
  fun read(workId: String): Uri = Uri.parse("chapter://read/${Uri.encode(workId)}")
  fun progress(workId: String): Uri = Uri.parse("chapter://progress/${Uri.encode(workId)}")
  fun shelf(shelfId: String): Uri = Uri.parse("chapter://shelf/${Uri.encode(shelfId)}")
  val library: Uri = Uri.parse("chapter://library")
  val session: Uri = Uri.parse("chapter://session")
  val goals: Uri = Uri.parse("chapter://goals")

  /**
   * Buttons that act without opening Chapter (docs/10 §3.2, HW4). They must match Dart's
   * `WidgetAction` (`widget_actions.dart`), which runs them in a background engine.
   */
  fun start(workId: String): Uri = Uri.parse("chapter-widget://start/${Uri.encode(workId)}")
  val pause: Uri = Uri.parse("chapter-widget://pause")
  val resume: Uri = Uri.parse("chapter-widget://resume")
  val stop: Uri = Uri.parse("chapter-widget://stop")

  /** Runs the action [uri] in place: Chapter's background entry point, no activity. */
  fun act(context: Context, uri: Uri): PendingIntent = HomeWidgetBackgroundIntent.getBroadcast(context, uri)

  /**
   * The template list rows fill in: a broadcast to [WidgetClickReceiver], which runs a
   * `chapter-widget://` action in place and opens Chapter for a `chapter://` link. A
   * collection has one template, and its rows need both (open the book, start reading).
   */
  fun rowTemplate(context: Context, requestCode: Int): PendingIntent {
    val intent = Intent(context, WidgetClickReceiver::class.java)
    var flags = PendingIntent.FLAG_UPDATE_CURRENT
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) flags = flags or PendingIntent.FLAG_MUTABLE
    return PendingIntent.getBroadcast(context, requestCode, intent, flags)
  }

  /** Opens Chapter at [uri]; `null` opens it as the launcher icon would. */
  fun open(context: Context, uri: Uri?): PendingIntent =
      HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, uri)

  /**
   * The template a collection's items fill in with their own link ([fillIn]). Mutable, so
   * the item's link can be added; it can only ever open Chapter's own activity.
   */
  fun template(context: Context, requestCode: Int): PendingIntent {
    val intent =
        Intent(context, MainActivity::class.java)
            .setAction(HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION)
    var flags = PendingIntent.FLAG_UPDATE_CURRENT
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) flags = flags or PendingIntent.FLAG_MUTABLE
    if (Build.VERSION.SDK_INT < 34) return PendingIntent.getActivity(context, requestCode, intent, flags)
    // As home_widget's own launch intent: the tap may open Chapter from the background.
    val options = ActivityOptions.makeBasic()
    if (Build.VERSION.SDK_INT >= 35) {
      options.setPendingIntentCreatorBackgroundActivityStartMode(
          ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED
      )
    } else {
      @Suppress("DEPRECATION")
      options.pendingIntentBackgroundActivityStartMode =
          ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED
    }
    return PendingIntent.getActivity(context, requestCode, intent, flags, options.toBundle())
  }

  fun fillIn(uri: Uri): Intent = Intent().setData(uri)
}
