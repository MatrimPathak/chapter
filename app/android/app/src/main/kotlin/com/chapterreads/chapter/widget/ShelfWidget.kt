package com.chapterreads.chapter.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import com.chapterreads.chapter.R
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Shelf (docs/10 §3.3, HW3; your design A): the shelf the reader chose when placing it
 * (Favourites or one of their own), its name, count and a row of covers with their series
 * numbers. A taller widget adds the reader's other shelves below it, a row each, and sizes
 * the covers so the shelves fill it from top to bottom; a narrower one shows fewer covers
 * per row ([layout]).
 */
class ShelfWidget : HomeWidgetProvider() {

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
    // Resized: draw it again for its new size.
    render(context, appWidgetManager, appWidgetId, WidgetSnapshot.load(context))
  }

  override fun onDeleted(context: Context, appWidgetIds: IntArray) {
    super.onDeleted(context, appWidgetIds)
    val edit = choices(context).edit()
    for (id in appWidgetIds) edit.remove(key(id))
    edit.apply()
  }

  /**
   * How many covers across, how wide each is (dp), how many shelves, and the space (dp) left
   * at each end of a row when smaller covers don't fill it.
   */
  data class Layout(val columns: Int, val coverWidthDp: Float, val shelves: Int, val rowInsetDp: Float)

  private class Section(
      val root: Int,
      val header: Int,
      val icon: Int,
      val title: Int,
      val count: Int,
      val more: Int,
      val moreLabel: Int,
      val moreIcon: Int,
      val message: Int,
      val row: Int,
      val covers: List<Int>,
  )

  companion object {
    private const val MAX_SHELVES = 6
    private const val MAX_COLUMNS = 6

    /** widget_shelf's sec0..sec5, each with its title row and covers 0..5. */
    private fun sections(context: Context): List<Section> {
      fun id(name: String) = context.resources.getIdentifier(name, "id", context.packageName)
      return (0 until MAX_SHELVES).map { n ->
        Section(
            root = id("sec$n"),
            header = id("sec${n}_header"),
            icon = id("sec${n}_icon"),
            title = id("sec${n}_title"),
            count = id("sec${n}_count"),
            more = id("sec${n}_more"),
            moreLabel = id("sec${n}_more_label"),
            moreIcon = id("sec${n}_more_icon"),
            message = id("sec${n}_message"),
            row = id("sec${n}_row"),
            covers = (0 until MAX_COLUMNS).map { c -> id("sec${n}_cover_$c") },
        )
      }
    }

    // widget_shelf, in dp: 12 padding each side and 4 around each cover; 10 above and below
    // everything; a shelf's title row (about 44) and 8 above its covers; 14 between shelves.
    private const val SIDE_DP = 24f
    private const val GAP_DP = 8f
    private const val VERTICAL_DP = 20f
    private const val TITLE_DP = 52f
    private const val BETWEEN_DP = 14f

    // Covers shrink to no less than this share of their full width to fit one more shelf.
    private const val MIN_SHRINK = 0.6f

    /**
     * The layout for a widget [widthDp] by [heightDp] showing up to [available] shelves.
     * At full size covers are 4 across (fewer as it narrows). Height is filled with shelves:
     * as many as fit at that size, or one more with smaller covers when it's most of the way
     * to fitting (then more of them fit across). Whatever is left is under the last shelf.
     */
    fun layout(widthDp: Float, heightDp: Float, available: Int = MAX_SHELVES): Layout {
      val baseColumns =
          when {
            widthDp >= 280f -> 4
            widthDp >= 200f -> 3
            else -> 2
          }
      val inner = widthDp - SIDE_DP
      val baseCover = inner / baseColumns - GAP_DP
      // The height shelves share, counting each shelf with the gap after it.
      val room = heightDp - VERTICAL_DP + BETWEEN_DP
      val limit = available.coerceIn(1, MAX_SHELVES)
      val fit = (room / (TITLE_DP + baseCover * 1.5f + BETWEEN_DP)).toInt().coerceIn(1, limit)
      if (fit < limit) {
        val more = fit + 1
        val smaller = (room / more - BETWEEN_DP - TITLE_DP) / 1.5f
        if (smaller >= baseCover * MIN_SHRINK) {
          val columns = (inner / (smaller + GAP_DP)).toInt().coerceIn(baseColumns, MAX_COLUMNS)
          return Layout(columns, smaller, more, ((inner - columns * (smaller + GAP_DP)) / 2f).coerceAtLeast(0f))
        }
      }
      return Layout(baseColumns, baseCover, fit, 0f)
    }

    /** The widget's size as placed, in dp (portrait: its width and its full height). */
    private fun size(manager: AppWidgetManager, id: Int): Pair<Float, Float> {
      val options = manager.getAppWidgetOptions(id)
      val w = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
      val h = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
      // Before the launcher reports a size: the size it's placed at (4x2).
      return if (w <= 0 || h <= 0) 300f to 180f else w.toFloat() to h.toFloat()
    }

    // Which shelf each placed widget shows. Chapter's own preferences, not the snapshot's:
    // the app rewrites those, and this choice belongs to the widget.
    private const val PREFS = "chapter_widget_shelves"

    private fun choices(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun key(id: Int) = "shelf_$id"

    fun chosenShelf(context: Context, id: Int): String? = choices(context).getString(key(id), null)

    fun choose(context: Context, id: Int, shelfId: String) {
      choices(context).edit().putString(key(id), shelfId).apply()
    }

    fun render(context: Context, manager: AppWidgetManager, id: Int, snapshot: WidgetSnapshot?) {
      val (w, h) = size(manager, id)
      manager.updateAppWidget(id, build(context, id, w, h, snapshot, chosenShelf(context, id)))
    }

    private fun build(
        context: Context,
        id: Int,
        widthDp: Float,
        heightDp: Float,
        snapshot: WidgetSnapshot?,
        shelfId: String?,
    ): RemoteViews {
      val views = RemoteViews(context.packageName, R.layout.widget_shelf)
      val sections = sections(context)
      val chosen = snapshot?.shelves?.firstOrNull { it.id == shelfId }

      // Chapter's neutral colours, as the other widgets.
      val palette = WidgetPalette.BASE
      WidgetDraw.cardLayers(context, views, palette, null)

      if (snapshot == null || chosen == null) {
        // Signed out, never chosen (placed before the picker could run), or deleted in the app.
        val body =
            when {
              snapshot == null -> R.string.widget_signed_out_body
              shelfId == null -> R.string.widget_shelf_choose_title
              else -> R.string.widget_shelf_removed
            }
        val section = sections[0]
        title(context, views, palette, section, context.getString(R.string.widget_shelf_name), null)
        views.setViewVisibility(section.more, View.GONE)
        message(context, views, palette, section, context.getString(body))
        for (other in sections.drop(1)) views.setViewVisibility(other.root, View.GONE)
        val tap = if (snapshot == null) WidgetLinks.open(context, null) else configure(context, id)
        views.setOnClickPendingIntent(R.id.widget_root, tap)
        return views
      }

      // The chosen shelf, then the others in the app's order (Favourites, then yours),
      // leaving out empty ones, as many as fit.
      val candidates = listOf(chosen) + snapshot.shelves.filter { it.id != chosen.id && it.books.isNotEmpty() }
      val fitted = layout(widthDp, heightDp, candidates.size)
      val shown = candidates.take(fitted.shelves)
      views.setOnClickPendingIntent(R.id.widget_root, WidgetLinks.open(context, WidgetLinks.shelf(chosen.id)))
      val covers = shown.sumOf { minOf(it.books.size, fitted.columns) }
      sections.forEachIndexed { i, section ->
        val shelf = shown.getOrNull(i)
        if (shelf == null) {
          views.setViewVisibility(section.root, View.GONE)
          return@forEachIndexed
        }
        views.setViewVisibility(section.root, View.VISIBLE)
        fill(context, views, palette, section, shelf, fitted, covers)
      }
      return views
    }

    /** One shelf: its title row, then a row of its first covers (or "No books" when empty). */
    private fun fill(
        context: Context,
        views: RemoteViews,
        palette: WidgetPalette,
        section: Section,
        shelf: WidgetShelf,
        layout: Layout,
        coversInWidget: Int,
    ) {
      val count =
          if (shelf.total == 1) context.getString(R.string.widget_shelf_count_one)
          else context.getString(R.string.widget_shelf_count, shelf.total)
      title(context, views, palette, section, shelf.name, count)
      views.setOnClickPendingIntent(section.header, WidgetLinks.open(context, WidgetLinks.shelf(shelf.id)))

      if (shelf.books.isEmpty()) {
        message(context, views, palette, section, context.getString(R.string.widget_shelf_empty))
        return
      }
      views.setViewVisibility(section.message, View.GONE)
      views.setViewVisibility(section.row, View.VISIBLE)
      // Smaller covers than the row's width: the row is inset so each is exactly its size.
      val inset = (layout.rowInsetDp * context.resources.displayMetrics.density).toInt()
      views.setViewPadding(section.row, inset, 0, inset, 0)
      section.covers.forEachIndexed { c, viewId ->
        if (c >= layout.columns) {
          // Gone, so the covers in use share the row's width.
          views.setViewVisibility(viewId, View.GONE)
          return@forEachIndexed
        }
        val book = shelf.books.getOrNull(c)
        if (book == null) {
          // Invisible, not gone: covers keep the same width however many there are.
          views.setViewVisibility(viewId, View.INVISIBLE)
          return@forEachIndexed
        }
        val cover = WidgetDraw.shelfCover(context, book, layout.coverWidthDp, coversInWidget)
        if (cover != null) views.setImageViewBitmap(viewId, cover)
        views.setContentDescription(viewId, listOfNotNull(book.title, book.seriesBadge).joinToString(", "))
        views.setViewVisibility(viewId, View.VISIBLE)
        views.setOnClickPendingIntent(viewId, WidgetLinks.open(context, WidgetLinks.book(book.workId)))
      }
    }

    private fun title(
        context: Context,
        views: RemoteViews,
        palette: WidgetPalette,
        section: Section,
        name: String,
        count: String?,
    ) {
      views.fill(context, section.icon, palette) { it.ink }
      views.setTextViewText(section.title, name)
      views.textColor(context, section.title, palette) { it.ink }
      WidgetDraw.setText(views, section.count, count)
      views.textColor(context, section.count, palette) { it.inkMuted }
      views.textColor(context, section.moreLabel, palette) { it.accent }
      views.fill(context, section.moreIcon, palette) { it.accent }
    }

    private fun message(
        context: Context,
        views: RemoteViews,
        palette: WidgetPalette,
        section: Section,
        body: String,
    ) {
      views.setViewVisibility(section.row, View.GONE)
      views.setViewVisibility(section.message, View.VISIBLE)
      views.setTextViewText(section.message, body)
      views.textColor(context, section.message, palette) { it.inkMuted }
    }

    /** Opens the shelf picker for widget [id]. */
    private fun configure(context: Context, id: Int): PendingIntent {
      val intent =
          Intent(context, ShelfWidgetConfigureActivity::class.java)
              .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
              .setData(Uri.parse("chapter-widget://shelf-config/$id"))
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
