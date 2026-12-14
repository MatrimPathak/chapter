package com.chapterreads.chapter.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.text.format.DateUtils
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.chapterreads.chapter.R
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Continue reading (docs/10 §3.1, HW2): the books in progress, a row each with a play button
 * that starts reading it; taller widgets show more rows, sized so whole rows fill it. The
 * rows come from [ContinueReadingService]. One row tall, it's just the first book, laid on
 * the card without the list. Chapter's own neutral colours, whatever the covers.
 *
 * During a reading session (HW4) the session's timer heads the widget (and is all of it,
 * one row tall): a countdown that ticks by itself, with Pause/Resume and Stop acting in
 * place. The rows below lose their play button, since a second session can't start.
 */
class ContinueReadingWidget : HomeWidgetProvider() {

  override fun onUpdate(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetIds: IntArray,
      widgetData: SharedPreferences,
  ) {
    val snapshot = WidgetSnapshot.load(widgetData)
    SessionEndReceiver.schedule(context, snapshot?.session)
    for (id in appWidgetIds) {
      appWidgetManager.updateAppWidget(id, build(context, id, snapshot, compact(appWidgetManager, id)))
    }
    appWidgetManager.notifyAppWidgetViewDataChanged(appWidgetIds, R.id.list)
  }

  override fun onAppWidgetOptionsChanged(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetId: Int,
      newOptions: Bundle,
  ) {
    // Resized: one row tall is the single book; taller, the rows are sized again to fill it.
    val snapshot = WidgetSnapshot.load(context)
    appWidgetManager.updateAppWidget(appWidgetId, build(context, appWidgetId, snapshot, compact(appWidgetManager, appWidgetId)))
    appWidgetManager.notifyAppWidgetViewDataChanged(intArrayOf(appWidgetId), R.id.list)
  }

  companion object {
    /** Below this height (dp) the widget is one row: the first book, not a list. */
    private const val COMPACT_BELOW_DP = 140

    /** A row's height (dp) aimed for: the one-row widget's, about a 5x1 cell. */
    private const val ROW_DP = 105f

    /** How tall (dp) each row is in a widget [heightDp] tall: whole rows fill it. */
    fun rowHeight(heightDp: Int): Float {
      if (heightDp <= 0) return ROW_DP
      val rows = Math.round(heightDp / ROW_DP).coerceAtLeast(1)
      return heightDp.toFloat() / rows
    }

    /**
     * The widget's height (dp) when it's one row tall, or null when it's taller (portrait
     * height; null too before the launcher says).
     */
    private fun compact(manager: AppWidgetManager, id: Int): Int? {
      val h = manager.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
      return h.takeIf { it in 1 until COMPACT_BELOW_DP }
    }

    private fun build(context: Context, id: Int, snapshot: WidgetSnapshot?, compact: Int?): RemoteViews {
      val views = RemoteViews(context.packageName, R.layout.widget_continue)
      val first = snapshot?.reading?.firstOrNull()
      if (snapshot == null || first == null) {
        views.setViewVisibility(R.id.list_card, View.GONE)
        views.setViewVisibility(R.id.empty, View.VISIBLE)
        val signedOut = snapshot == null
        views.setTextViewText(
            R.id.empty_body,
            context.getString(if (signedOut) R.string.widget_signed_out_body else R.string.widget_pick_body),
        )
        views.setTextViewText(
            R.id.empty_button_label,
            context.getString(if (signedOut) R.string.widget_open_chapter else R.string.widget_open_library),
        )
        val open = WidgetLinks.open(context, if (signedOut) null else WidgetLinks.library)
        views.setOnClickPendingIntent(R.id.empty, open)
        views.setOnClickPendingIntent(R.id.empty_button, open)
        return views
      }
      views.setViewVisibility(R.id.list_card, View.VISIBLE)
      views.setViewVisibility(R.id.empty, View.GONE)

      val palette = WidgetPalette.BASE
      WidgetDraw.cardLayers(context, views, palette, null)
      val session = snapshot.session
      if (session != null) {
        // The timer, one row tall; taller, it heads the list.
        val rowDp = compact?.toFloat() ?: rowHeight(heightOf(context, id))
        timer(context, views, palette, session, snapshot, rowDp)
        views.setViewVisibility(R.id.compact, View.GONE)
        views.setViewVisibility(R.id.list_content, View.VISIBLE)
        if (compact != null) {
          views.setViewVisibility(R.id.list, View.GONE)
          return views
        }
        views.setViewVisibility(R.id.list, View.VISIBLE)
        list(context, views, id)
        return views
      }
      views.setViewVisibility(R.id.timer, View.GONE)
      views.setViewVisibility(R.id.list, View.VISIBLE)
      if (compact != null) {
        views.setViewVisibility(R.id.list_content, View.GONE)
        views.setViewVisibility(R.id.compact, View.VISIBLE)
        compactBook(context, views, palette, first, compact)
        return views
      }
      views.setViewVisibility(R.id.compact, View.GONE)
      views.setViewVisibility(R.id.list_content, View.VISIBLE)
      list(context, views, id)
      return views
    }

    private fun heightOf(context: Context, id: Int): Int =
        AppWidgetManager.getInstance(context)
            .getAppWidgetOptions(id)
            .getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)

    /** The rows, from [ContinueReadingService]. */
    private fun list(context: Context, views: RemoteViews, id: Int) {
      val adapter =
          Intent(context, ContinueReadingService::class.java)
              .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
              .setData(Uri.parse("chapter-widget://continue/$id"))
      @Suppress("DEPRECATION") views.setRemoteAdapter(R.id.list, adapter)
      // A broadcast, not an activity: a row's play button acts in place (HW4).
      views.setPendingIntentTemplate(R.id.list, WidgetLinks.rowTemplate(context, 100_000 + id))
    }

    /**
     * The live session: its book, then the time. Running, a countdown to the stored end
     * that ticks by itself; paused, the time left; ended (or past its end), "Session ended",
     * and a tap opens Chapter's summary. Pause/Resume and Stop act without opening Chapter.
     */
    private fun timer(
        context: Context,
        views: RemoteViews,
        palette: WidgetPalette,
        session: WidgetSession,
        snapshot: WidgetSnapshot,
        rowDp: Float,
    ) {
      views.setViewVisibility(R.id.timer, View.VISIBLE)
      val book = snapshot.reading.firstOrNull { it.workId == session.workId }
      val title = session.title ?: book?.title.orEmpty()
      val coverKey = session.coverKey ?: book?.coverKey
      val square = if (session.coverKey != null) session.squareCover else book?.squareCover ?: false
      val coverH = (rowDp - 24f).coerceAtLeast(48f)
      val coverW = if (square) coverH else coverH / 1.5f
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        views.setViewLayoutHeight(R.id.timer, rowDp, TypedValue.COMPLEX_UNIT_DIP)
        views.setViewLayoutWidth(R.id.timer_cover, coverW, TypedValue.COMPLEX_UNIT_DIP)
        views.setViewLayoutHeight(R.id.timer_cover, coverH, TypedValue.COMPLEX_UNIT_DIP)
      }
      val cover = WidgetDraw.cover(context, coverKey, title, book?.monogram ?: 0, coverW, coverH)
      if (cover != null) views.setImageViewBitmap(R.id.timer_cover, cover)
      views.setContentDescription(R.id.timer_cover, context.getString(R.string.widget_cover_of, title))
      views.setTextViewText(R.id.timer_title, title)
      views.textColor(context, R.id.timer_title, palette) { it.ink }
      views.textColor(context, R.id.timer_clock, palette) { it.ink }
      views.textColor(context, R.id.timer_status, palette) { it.inkMuted }

      val now = System.currentTimeMillis()
      val shown = session.shown(now)
      when (shown) {
        WidgetSession.Shown.RUNNING -> {
          // Chronometer counts against elapsedRealtime: the same end, on that clock.
          val base = SystemClock.elapsedRealtime() + (session.endsAtMs!! - now)
          views.setViewVisibility(R.id.timer_clock, View.VISIBLE)
          views.setChronometerCountDown(R.id.timer_clock, true)
          views.setChronometer(R.id.timer_clock, base, null, true)
          views.setTextViewText(R.id.timer_status, context.getString(R.string.widget_reading_now))
        }
        WidgetSession.Shown.PAUSED -> {
          views.setChronometer(R.id.timer_clock, SystemClock.elapsedRealtime(), null, false)
          views.setViewVisibility(R.id.timer_clock, View.GONE)
          views.setTextViewText(
              R.id.timer_status,
              context.getString(R.string.widget_paused_left, DateUtils.formatElapsedTime(session.remainingSec.toLong())),
          )
        }
        WidgetSession.Shown.ENDED -> {
          views.setChronometer(R.id.timer_clock, SystemClock.elapsedRealtime(), null, false)
          views.setViewVisibility(R.id.timer_clock, View.GONE)
          views.setTextViewText(
              R.id.timer_status,
              context.getString(R.string.widget_session_ended) + " · " + context.getString(R.string.widget_save_in_chapter),
          )
        }
      }
      // Paused and ended put the title over the status; running, the clock speaks.
      views.setTextViewTextSize(
          R.id.timer_title,
          TypedValue.COMPLEX_UNIT_SP,
          if (shown == WidgetSession.Shown.RUNNING) 16f else 18f,
      )

      val live = shown != WidgetSession.Shown.ENDED
      views.setViewVisibility(R.id.timer_toggle, if (live) View.VISIBLE else View.GONE)
      views.setViewVisibility(R.id.timer_stop, if (live) View.VISIBLE else View.GONE)
      if (live) {
        val running = shown == WidgetSession.Shown.RUNNING
        views.setImageViewResource(R.id.timer_toggle_icon, if (running) R.drawable.ic_widget_pause else R.drawable.ic_widget_play)
        views.setContentDescription(
            R.id.timer_toggle,
            context.getString(if (running) R.string.widget_pause else R.string.widget_resume),
        )
        views.setContentDescription(R.id.timer_stop, context.getString(R.string.widget_stop))
        views.fill(context, R.id.timer_toggle_bg, palette) { it.accent }
        views.fill(context, R.id.timer_toggle_icon, palette) { it.onAccent }
        views.fill(context, R.id.timer_stop_bg, palette) { it.muted }
        views.fill(context, R.id.timer_stop_icon, palette) { it.ink }
        views.setOnClickPendingIntent(
            R.id.timer_toggle,
            WidgetLinks.act(context, if (running) WidgetLinks.pause else WidgetLinks.resume),
        )
        views.setOnClickPendingIntent(R.id.timer_stop, WidgetLinks.act(context, WidgetLinks.stop))
      }
      // The timer opens the session screen, or the summary once it has ended.
      views.setOnClickPendingIntent(R.id.timer, WidgetLinks.open(context, WidgetLinks.session))
    }

    /** One row tall: the first book's cover (the card's full height), title, progress, play. */
    private fun compactBook(context: Context, views: RemoteViews, palette: WidgetPalette, book: WidgetBook, heightDp: Int) {
      val coverH = (heightDp - 24).coerceAtLeast(48).toFloat()
      val coverW = if (book.squareCover) coverH else coverH / 1.5f
      val cover = WidgetDraw.cover(context, book.coverKey, book.title, book.monogram, coverW, coverH)
      // The card's full height, at the cover's shape (Android 12+; before, the layout's 54x81).
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        views.setViewLayoutWidth(R.id.compact_cover, coverW, TypedValue.COMPLEX_UNIT_DIP)
        views.setViewLayoutHeight(R.id.compact_cover, coverH, TypedValue.COMPLEX_UNIT_DIP)
      }
      if (cover != null) views.setImageViewBitmap(R.id.compact_cover, cover)
      views.setContentDescription(R.id.compact_cover, context.getString(R.string.widget_cover_of, book.title))
      views.setTextViewText(R.id.compact_title, book.title)
      views.textColor(context, R.id.compact_title, palette) { it.ink }
      WidgetDraw.setText(views, R.id.compact_meta, book.progressLabel.ifEmpty { book.author })
      views.textColor(context, R.id.compact_meta, palette) { it.inkMuted }
      val progress = book.progress
      if (progress == null) {
        views.setViewVisibility(R.id.compact_progress, View.GONE)
      } else {
        views.setViewVisibility(R.id.compact_progress, View.VISIBLE)
        views.setProgressBar(R.id.compact_progress, 1000, (progress.coerceIn(0.0, 1.0) * 1000).toInt(), false)
        views.progressColors(R.id.compact_progress, palette)
      }
      views.fill(context, R.id.compact_play_bg, palette) { it.accent }
      views.fill(context, R.id.compact_play_icon, palette) { it.onAccent }
      views.setContentDescription(R.id.compact_play, context.getString(R.string.widget_start_reading, book.title))
      views.setOnClickPendingIntent(R.id.list_card, WidgetLinks.open(context, WidgetLinks.book(book.workId)))
      views.setOnClickPendingIntent(R.id.compact_play, WidgetLinks.act(context, WidgetLinks.start(book.workId)))
    }
  }
}
