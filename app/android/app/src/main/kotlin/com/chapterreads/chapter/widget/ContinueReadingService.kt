package com.chapterreads.chapter.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import com.chapterreads.chapter.R

/** The rows of the Continue reading list: one per book in progress, Home's order. */
class ContinueReadingService : RemoteViewsService() {
  override fun onGetViewFactory(intent: Intent): RemoteViewsFactory =
      ContinueReadingFactory(
          applicationContext,
          intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID),
      )
}

private class ContinueReadingFactory(private val context: Context, private val widgetId: Int) :
    RemoteViewsService.RemoteViewsFactory {

  private var books: List<WidgetBook> = emptyList()

  // A session is live (or ended, unsaved): rows can't start another.
  private var sessionLive = false

  // Chapter's neutral colours, as the card behind the rows.
  private val palette = WidgetPalette.BASE

  override fun onCreate() {
    // Nothing to set up: onDataSetChanged loads the books each time the list redraws.
  }

  // Each row's height (dp), so whole rows fill the widget.
  private var rowHeight = 105f

  override fun onDataSetChanged() {
    // The book being read (Home's featured one) first, then the rest, most read first.
    val snapshot = WidgetSnapshot.load(context)
    sessionLive = snapshot?.session != null
    val reading = snapshot?.reading.orEmpty()
    books = reading.take(1) + reading.drop(1).sortedByDescending { it.progress ?: 0.0 }
    val h =
        AppWidgetManager.getInstance(context)
            .getAppWidgetOptions(widgetId)
            .getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
    rowHeight = ContinueReadingWidget.rowHeight(h)
  }

  override fun onDestroy() {
    // Nothing to release: the service holds only the loaded list.
  }

  override fun getCount(): Int = books.size

  override fun getViewAt(position: Int): RemoteViews {
    val views = RemoteViews(context.packageName, R.layout.widget_row)
    val book = books.getOrNull(position) ?: return views

    // The row's height, and the cover as tall as it allows (Android 12+; before, 105 and 54x81).
    val coverH = (rowHeight - 24f).coerceAtLeast(48f)
    val coverW = if (book.squareCover) coverH else coverH / 1.5f
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
      views.setViewLayoutHeight(R.id.row_root, rowHeight, TypedValue.COMPLEX_UNIT_DIP)
      views.setViewLayoutWidth(R.id.row_cover, coverW, TypedValue.COMPLEX_UNIT_DIP)
      views.setViewLayoutHeight(R.id.row_cover, coverH, TypedValue.COMPLEX_UNIT_DIP)
    }
    val cover = WidgetDraw.cover(context, book.coverKey, book.title, book.monogram, coverW, coverH)
    if (cover != null) views.setImageViewBitmap(R.id.row_cover, cover)
    views.setContentDescription(R.id.row_cover, context.getString(R.string.widget_cover_of, book.title))

    views.setTextViewText(R.id.row_title, book.title)
    views.textColor(context, R.id.row_title, palette) { it.ink }
    WidgetDraw.setText(views, R.id.row_meta, book.progressLabel.ifEmpty { book.author })
    views.textColor(context, R.id.row_meta, palette) { it.inkMuted }

    val progress = book.progress
    if (progress == null) {
      views.setViewVisibility(R.id.row_progress, View.GONE)
    } else {
      views.setViewVisibility(R.id.row_progress, View.VISIBLE)
      views.setProgressBar(R.id.row_progress, 1000, (progress.coerceIn(0.0, 1.0) * 1000).toInt(), false)
      views.progressColors(R.id.row_progress, palette)
    }

    views.fill(context, R.id.row_play_bg, palette) { it.accent }
    views.fill(context, R.id.row_play_icon, palette) { it.onAccent }
    views.setContentDescription(R.id.row_play, context.getString(R.string.widget_start_reading, book.title))

    views.setOnClickFillInIntent(R.id.row_root, WidgetLinks.fillIn(WidgetLinks.book(book.workId)))
    // During a session there's no second one to start: no play button (HW4).
    if (sessionLive) {
      views.setViewVisibility(R.id.row_play, View.GONE)
    } else {
      views.setViewVisibility(R.id.row_play, View.VISIBLE)
      views.setOnClickFillInIntent(R.id.row_play, WidgetLinks.fillIn(WidgetLinks.start(book.workId)))
    }
    return views
  }

  override fun getLoadingView(): RemoteViews? = null

  override fun getViewTypeCount(): Int = 1

  override fun getItemId(position: Int): Long = books.getOrNull(position)?.workId?.hashCode()?.toLong() ?: 0L

  override fun hasStableIds(): Boolean = true
}
