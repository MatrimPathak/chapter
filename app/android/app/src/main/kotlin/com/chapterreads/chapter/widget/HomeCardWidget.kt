package com.chapterreads.chapter.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.chapterreads.chapter.R
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Continue reading card (docs/10 §3.2, HW2): Home's featured Continue reading card
 * (ContinueReadingCard) for the book being read, part for part: the cover with its series
 * number, Read and Update under it, title, author, progress, the meta line with
 * "≈ Approximate", and each edition's progress, in Chapter's neutral colours.
 * Under it, as on Home, "Also reading": the other books in progress, their covers as tall
 * as a 5x4 widget makes them, more rows of them when it's taller. At 5x3 there's no room for
 * it, and the featured cover grows instead.
 */
class HomeCardWidget : HomeWidgetProvider() {

  override fun onUpdate(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetIds: IntArray,
      widgetData: SharedPreferences,
  ) {
    val snapshot = WidgetSnapshot.load(widgetData)
    SessionEndReceiver.schedule(context, snapshot?.session)
    for (id in appWidgetIds) appWidgetManager.updateAppWidget(id, build(context, appWidgetManager, id, snapshot))
  }

  override fun onAppWidgetOptionsChanged(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetId: Int,
      newOptions: Bundle,
  ) {
    appWidgetManager.updateAppWidget(
        appWidgetId,
        build(context, appWidgetManager, appWidgetId, WidgetSnapshot.load(context)),
    )
  }

  private data class EditionRow(val root: Int, val name: Int, val percent: Int, val bar: Int)

  companion object {
    private val ROWS =
        listOf(
            EditionRow(R.id.edition_0, R.id.edition_name_0, R.id.edition_percent_0, R.id.edition_bar_0),
            EditionRow(R.id.edition_1, R.id.edition_name_1, R.id.edition_percent_1, R.id.edition_bar_1),
            EditionRow(R.id.edition_2, R.id.edition_name_2, R.id.edition_percent_2, R.id.edition_bar_2),
        )

    private const val MAX_ALSO_COVER_DP = 150f
    private const val MIN_ALSO_COVER_DP = 60f

    // The featured card's left column besides the cover: 16 padding above and below, 12
    // above Read, the two 48 buttons and 8 between them.
    private const val LEFT_FIXED_DP = 16f + 16f + 12f + 48f + 8f + 48f

    /**
     * How tall (dp) Also reading's covers are in [room] dp: less its title (about 26), the 8
     * under it and 16 below; never taller than a 5x4 widget gives them.
     */
    private fun alsoCoverHeight(room: Float): Float = (room - 26f - 8f - 16f).coerceAtMost(MAX_ALSO_COVER_DP)

    private val ALSO_ROW_IDS = listOf(R.id.also_row_0, R.id.also_row_1, R.id.also_row_2)
    private val ALSO_ROWS =
        listOf(
            listOf(R.id.also_0_0, R.id.also_0_1, R.id.also_0_2, R.id.also_0_3, R.id.also_0_4, R.id.also_0_5),
            listOf(R.id.also_1_0, R.id.also_1_1, R.id.also_1_2, R.id.also_1_3, R.id.also_1_4, R.id.also_1_5),
            listOf(R.id.also_2_0, R.id.also_2_1, R.id.also_2_2, R.id.also_2_3, R.id.also_2_4, R.id.also_2_5),
        )

    /**
     * About how tall (dp) the featured card is for [book]: the taller of its two columns
     * (the cover with Read and Update; title, author, progress, meta and editions).
     */
    private fun featuredHeight(book: WidgetBook): Float {
      val left = (if (book.squareCover) 96f else 144f) + 12f + 48f + 8f + 48f
      val editions = book.editions.size.coerceAtMost(3)
      val right = 62f + 16f + 16f + 6f + 4f + 18f + (if (editions > 1) 12f + 20f + editions * 32f else 0f)
      return 32f + maxOf(left, right)
    }

    private fun build(context: Context, manager: AppWidgetManager, id: Int, snapshot: WidgetSnapshot?): RemoteViews {
      val views = RemoteViews(context.packageName, R.layout.widget_home_card)
      val book = snapshot?.reading?.firstOrNull()
      if (book == null) {
        empty(context, views, signedOut = snapshot == null)
        return views
      }
      views.setViewVisibility(R.id.card, View.VISIBLE)
      views.setViewVisibility(R.id.empty, View.GONE)

      val palette = WidgetPalette.BASE
      WidgetDraw.cardLayers(context, views, palette, null)

      val options = manager.getAppWidgetOptions(id)
      val w = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0).takeIf { it > 0 } ?: 400
      val h = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0).takeIf { it > 0 } ?: 400
      // 5x4: Home's 96dp cover, with Also reading under the card. 5x3 has no room for Also
      // reading, so the cover grows to fill the height instead of leaving it empty.
      val others = snapshot.reading.drop(1)
      val alsoRoom = h - featuredHeight(book)
      val alsoShown = others.isNotEmpty() && alsoCoverHeight(alsoRoom) >= MIN_ALSO_COVER_DP
      val aspect = if (book.squareCover) 1f else 1.5f
      val coverW =
          if (alsoShown || Build.VERSION.SDK_INT < Build.VERSION_CODES.S) 96f
          else ((h - LEFT_FIXED_DP) / aspect).coerceIn(96f, w * 0.36f)
      val coverH = coverW * aspect
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        views.setViewLayoutWidth(R.id.left_column, coverW, TypedValue.COMPLEX_UNIT_DIP)
        // Both sides: the layout's frame is 96 wide, so a taller cover alone would be cropped
        // to a narrow strip instead of keeping the book's shape.
        views.setViewLayoutWidth(R.id.cover_frame, coverW, TypedValue.COMPLEX_UNIT_DIP)
        views.setViewLayoutHeight(R.id.cover_frame, coverH, TypedValue.COMPLEX_UNIT_DIP)
      }
      val cover = WidgetDraw.cover(context, book.coverKey, book.title, book.monogram, coverW, coverH)
      if (cover != null) views.setImageViewBitmap(R.id.cover, cover)
      views.setContentDescription(R.id.cover, context.getString(R.string.widget_cover_of, book.title))
      WidgetDraw.setText(views, R.id.series_badge, book.seriesBadge)

      views.fill(context, R.id.read_bg, palette) { it.accent }
      views.fill(context, R.id.read_icon, palette) { it.onAccent }
      views.textColor(context, R.id.read_label, palette) { it.onAccent }
      views.fill(context, R.id.update_bg, palette) { it.muted }
      views.textColor(context, R.id.update_label, palette) { it.ink }

      views.setTextViewText(R.id.title, book.title)
      views.textColor(context, R.id.title, palette) { it.ink }
      WidgetDraw.setText(views, R.id.author, book.author)
      views.textColor(context, R.id.author, palette) { it.inkMuted }

      // ChapterProgressBar(fraction: progress ?? 0).
      views.setProgressBar(R.id.progress, 1000, ((book.progress ?: 0.0).coerceIn(0.0, 1.0) * 1000).toInt(), false)
      views.progressColors(R.id.progress, palette)
      WidgetDraw.setText(views, R.id.meta, book.progressLabel)
      views.textColor(context, R.id.meta, palette) { it.inkMuted }
      views.setViewVisibility(R.id.approximate, if (book.isApproximate) View.VISIBLE else View.GONE)
      views.textColor(context, R.id.approximate, palette) { it.inkMuted }

      editions(context, views, palette, book)
      alsoReading(context, views, palette, if (alsoShown) others else emptyList(), w.toFloat(), alsoRoom)

      views.setOnClickPendingIntent(R.id.card, WidgetLinks.open(context, WidgetLinks.book(book.workId)))
      // Read starts a session in place (HW4); during one it opens the session screen, as
      // this card doesn't turn into the timer (docs/10 Q10).
      views.setOnClickPendingIntent(
          R.id.read,
          if (snapshot.session == null) WidgetLinks.act(context, WidgetLinks.start(book.workId))
          else WidgetLinks.open(context, WidgetLinks.session),
      )
      views.setOnClickPendingIntent(R.id.update, WidgetLinks.open(context, WidgetLinks.progress(book.workId)))
      return views
    }

    /** No book to show: signed out, or nothing being read. */
    private fun empty(context: Context, views: RemoteViews, signedOut: Boolean) {
      views.setViewVisibility(R.id.card, View.GONE)
      views.setViewVisibility(R.id.empty, View.VISIBLE)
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
    }

    /**
     * "Also reading" in the [room] (dp) under the featured card: the other books' covers in
     * rows. Covers are never taller than a 5x4 widget makes them ([MAX_ALSO_COVER_DP]): a
     * taller widget gets another row of books instead, up to 3. Hidden with no other books or
     * no room.
     */
    private fun alsoReading(
        context: Context,
        views: RemoteViews,
        palette: WidgetPalette,
        others: List<WidgetBook>,
        widthDp: Float,
        room: Float,
    ) {
      // The title (about 26) and 8 under it, and 16 below the covers.
      val avail = room - 26f - 8f - 16f
      if (others.isEmpty() || avail.coerceAtMost(MAX_ALSO_COVER_DP) < MIN_ALSO_COVER_DP) {
        views.setViewVisibility(R.id.also, View.GONE)
        return
      }
      views.setViewVisibility(R.id.also, View.VISIBLE)
      views.textColor(context, R.id.also_title, palette) { it.ink }

      // Rows (8 apart) so that none is taller than the cap; before Android 12 a row's height
      // can't be set, so one row at the layout's 140.
      val canSize = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
      fun heightFor(rows: Int) = ((avail - 8f * (rows - 1)) / rows).coerceAtMost(MAX_ALSO_COVER_DP)
      fun acrossFor(coverH: Float) =
          ((widthDp - 32f + 8f) / (coverH / 1.5f * 1.08f + 8f)).toInt().coerceIn(1, ALSO_ROWS[0].size)
      var rows =
          if (!canSize) 1
          else Math.ceil(((avail + 8f) / (MAX_ALSO_COVER_DP + 8f)).toDouble()).toInt().coerceIn(1, ALSO_ROWS.size)
      // No more rows than there are books for.
      val needed = Math.ceil(others.size.toDouble() / acrossFor(heightFor(rows))).toInt()
      rows = rows.coerceAtMost(needed.coerceAtLeast(1))
      val coverH = if (canSize) heightFor(rows) else 140f
      val coverW = coverH / 1.5f
      val across = acrossFor(coverH)
      val shown = others.take(rows * across)

      ALSO_ROWS.forEachIndexed { r, cells ->
        val rowId = ALSO_ROW_IDS[r]
        if (r >= rows) {
          views.setViewVisibility(rowId, View.GONE)
          return@forEachIndexed
        }
        views.setViewVisibility(rowId, View.VISIBLE)
        if (canSize) views.setViewLayoutHeight(rowId, coverH, TypedValue.COMPLEX_UNIT_DIP)
        cells.forEachIndexed { c, viewId ->
          val book = if (c < across) shown.getOrNull(r * across + c) else null
          alsoCover(context, views, viewId, book, coverW, shown.size)
        }
      }
    }

    /** One "Also reading" cover, or the cell hidden with no [book] for it. */
    private fun alsoCover(
        context: Context,
        views: RemoteViews,
        viewId: Int,
        book: WidgetBook?,
        coverW: Float,
        count: Int,
    ) {
      if (book == null) {
        views.setViewVisibility(viewId, View.GONE)
        return
      }
      val cover =
          WidgetDraw.shelfCover(
              context,
              WidgetShelfBook(
                  workId = book.workId,
                  title = book.title,
                  coverKey = book.coverKey,
                  monogram = book.monogram,
                  seriesBadge = book.seriesBadge,
              ),
              coverW,
              count,
          )
      if (cover != null) views.setImageViewBitmap(viewId, cover)
      views.setContentDescription(viewId, book.title)
      views.setViewVisibility(viewId, View.VISIBLE)
      views.setOnClickPendingIntent(viewId, WidgetLinks.open(context, WidgetLinks.book(book.workId)))
    }

    /** Each edition's own progress, shown when the book is read in more than one (as Home). */
    private fun editions(context: Context, views: RemoteViews, palette: WidgetPalette, book: WidgetBook) {
      val shown = book.editions.take(ROWS.size)
      val several = shown.size > 1
      views.setViewVisibility(R.id.editions, if (several) View.VISIBLE else View.GONE)
      views.textColor(context, R.id.editions_title, palette) { it.ink }
      ROWS.forEachIndexed { i, row ->
        val edition = shown.getOrNull(i)
        if (!several || edition == null) {
          views.setViewVisibility(row.root, View.GONE)
          return@forEachIndexed
        }
        views.setViewVisibility(row.root, View.VISIBLE)
        views.setTextViewText(row.name, edition.name)
        views.setTextViewText(row.percent, edition.percentLabel)
        views.textColor(context, row.name, palette) { it.inkMuted }
        views.textColor(context, row.percent, palette) { it.inkMuted }
        views.setProgressBar(row.bar, 1000, (edition.fraction.coerceIn(0.0, 1.0) * 1000).toInt(), false)
        views.progressColors(row.bar, palette)
      }
    }
  }
}
