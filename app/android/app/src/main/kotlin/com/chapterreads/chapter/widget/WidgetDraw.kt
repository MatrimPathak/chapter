package com.chapterreads.chapter.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Build
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.view.View
import android.widget.RemoteViews
import com.chapterreads.chapter.R
import kotlin.math.roundToInt

/** Drawing shared by the widgets: covers, monograms and the card behind the content. */
object WidgetDraw {

  /** The cover image, or the app's monogram cover when there's no file. */
  fun cover(context: Context, coverKey: String?, title: String, monogram: Int, widthDp: Float, heightDp: Float): Bitmap? =
      WidgetImages.cover(context, coverKey, widthDp) ?: monogram(context, title, monogram, widthDp, heightDp)

  /**
   * `_MonogramCover`: the title on one of the placeholder colours, initials when narrow.
   * Drawn in the current light or dark mode (a bitmap can't follow a later switch).
   */
  fun monogram(context: Context, title: String, index: Int, widthDp: Float, heightDp: Float): Bitmap? {
    val density = minOf(context.resources.displayMetrics.density, 2f)
    val w = (widthDp * density).roundToInt().coerceAtLeast(1)
    val h = (heightDp * density).roundToInt().coerceAtLeast(1)
    return try {
      val night = isNight(context)
      val colors = if (night) WidgetPalette.PLACEHOLDERS_DARK else WidgetPalette.PLACEHOLDERS_LIGHT
      val ink = if (night) WidgetPalette.DARK.ink else WidgetPalette.LIGHT.ink
      val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.RGB_565)
      val canvas = Canvas(bitmap)
      canvas.drawColor(colors[Math.floorMod(index, colors.size)])
      val paint =
          TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = ink
            typeface = serif(context)
          }
      val narrow = widthDp < 72
      val text = if (narrow) initials(title) else title
      paint.textSize = (if (narrow) 18f else 14f) * density
      val pad = (8 * density).roundToInt()
      val width = (w - 2 * pad).coerceAtLeast(1)
      val layout =
          StaticLayout.Builder.obtain(text, 0, text.length, paint, width)
              .setAlignment(Layout.Alignment.ALIGN_CENTER)
              .setMaxLines(if (narrow) 1 else 4)
              .setEllipsize(android.text.TextUtils.TruncateAt.END)
              .build()
      canvas.save()
      canvas.translate(pad.toFloat(), ((h - layout.height) / 2f).coerceAtLeast(pad.toFloat()))
      layout.draw(canvas)
      canvas.restore()
      bitmap
    } catch (e: Exception) {
      null
    } catch (e: OutOfMemoryError) {
      null
    }
  }

  /**
   * A shelf cover [widthDp] wide as the design draws it: the whole cover at 2:3 (cropped to it, as the
   * app's covers are), rounded corners, and its series number ("#3") in a light pill in the
   * corner. Drawn here because a widget can neither round an image to its own shape nor use
   * the app's fonts.
   */
  fun shelfCover(context: Context, book: WidgetShelfBook, widthDp: Float, count: Int): Bitmap? {
    val wDp = widthDp.coerceAtLeast(24f)
    val hDp = wDp * 1.5f
    // All [count] covers travel in one widget update, which has a size limit: keep them to
    // about 600 KB together, and never sharper than twice the screen's density allows.
    val budget = kotlin.math.sqrt(150_000f / (count.coerceAtLeast(1) * wDp * hDp))
    val density = minOf(context.resources.displayMetrics.density, 2f, budget)
    val w = (wDp * density).roundToInt()
    val h = (hDp * density).roundToInt()
    return try {
      val source = WidgetImages.cover(context, book.coverKey, wDp) ?: monogram(context, book.title, book.monogram, wDp, hDp)
      val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
      val canvas = Canvas(out)
      val radius = 6 * density
      val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
      if (source != null) {
        // Centre-crop the cover into 2:3.
        val scale = maxOf(w.toFloat() / source.width, h.toFloat() / source.height)
        val matrix =
            android.graphics.Matrix().apply {
              setScale(scale, scale)
              postTranslate((w - source.width * scale) / 2f, (h - source.height * scale) / 2f)
            }
        paint.shader =
            android.graphics.BitmapShader(source, android.graphics.Shader.TileMode.CLAMP, android.graphics.Shader.TileMode.CLAMP)
                .apply { setLocalMatrix(matrix) }
      } else {
        paint.color = WidgetPalette.PLACEHOLDERS_DARK[0]
      }
      canvas.drawRoundRect(0f, 0f, w.toFloat(), h.toFloat(), radius, radius, paint)

      val badge = book.seriesBadge
      if (!badge.isNullOrEmpty()) {
        val text =
            Paint(Paint.ANTI_ALIAS_FLAG).apply {
              color = 0xFF1B1C1C.toInt()
              textSize = 10 * density
              typeface = sansBold(context)
            }
        val padX = 6 * density
        val pillH = 16 * density
        val pillW = text.measureText(badge) + 2 * padX
        val margin = 4 * density
        val right = w - margin
        val bottom = h - margin
        val pill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xEBF4EFEA.toInt() }
        canvas.drawRoundRect(right - pillW, bottom - pillH, right, bottom, pillH / 2, pillH / 2, pill)
        val fm = text.fontMetrics
        canvas.drawText(badge, right - pillW + padX, bottom - pillH / 2 - (fm.ascent + fm.descent) / 2, text)
      }
      out
    } catch (e: Exception) {
      null
    } catch (e: OutOfMemoryError) {
      null
    }
  }

  private fun sansBold(context: Context): Typeface =
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        try {
          context.resources.getFont(R.font.plusjakartasans_700)
        } catch (e: Exception) {
          Typeface.DEFAULT_BOLD
        }
      } else {
        Typeface.DEFAULT_BOLD
      }

  private fun initials(title: String): String =
      title.split(' ').filter { it.isNotBlank() }.take(2).joinToString("") { it.take(1).uppercase() }

  private fun serif(context: Context): Typeface =
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        try {
          context.resources.getFont(R.font.newsreader_600)
        } catch (e: Exception) {
          Typeface.SERIF
        }
      } else {
        Typeface.SERIF
      }

  /**
   * Colours the card behind a book (widget_card_layers): paper, the blurred cover if the app
   * made one, the card colour over it (72 % with a backdrop, as `_CoverBackdrop`), the outline.
   */
  fun cardLayers(context: Context, views: RemoteViews, palette: WidgetPalette, coverKey: String?) {
    views.fill(context, R.id.card_paper, palette) { it.paper }
    views.fill(context, R.id.card_wash, palette) { it.card }
    views.fill(context, R.id.card_outline, palette) { it.line }
    val backdrop = WidgetImages.backdrop(context, coverKey)
    if (backdrop != null) {
      views.setImageViewBitmap(R.id.card_backdrop, backdrop)
      views.setViewVisibility(R.id.card_backdrop, View.VISIBLE)
      views.setInt(R.id.card_wash, "setImageAlpha", (0.72 * 255).roundToInt())
    } else {
      views.setViewVisibility(R.id.card_backdrop, View.GONE)
      views.setInt(R.id.card_wash, "setImageAlpha", 255)
    }
  }

  /**
   * A widget's title row (widget_header): [icon], [title], an optional [count] under it, and
   * "[more] ›" on the right, in the palette's ink and accent.
   */
  fun header(
      context: Context,
      views: RemoteViews,
      palette: WidgetPalette,
      icon: Int,
      title: String,
      count: String?,
      more: String,
  ) {
    views.setImageViewResource(R.id.header_icon, icon)
    views.fill(context, R.id.header_icon, palette) { it.ink }
    views.setTextViewText(R.id.header_title, title)
    views.textColor(context, R.id.header_title, palette) { it.ink }
    setText(views, R.id.header_count, count)
    views.textColor(context, R.id.header_count, palette) { it.inkMuted }
    views.setTextViewText(R.id.header_more_label, more)
    views.textColor(context, R.id.header_more_label, palette) { it.accent }
    views.fill(context, R.id.header_more_icon, palette) { it.accent }
  }

  /**
   * A goal's ring (docs/10 §11.1), white so it can be tinted for light and dark: the whole
   * circle for the track, or the arc for [fraction] from the top, clockwise, round-capped.
   */
  fun ring(context: Context, sizeDp: Float, fraction: Double?): Bitmap? {
    val density = context.resources.displayMetrics.density
    val px = (sizeDp * density).roundToInt().coerceAtLeast(1)
    val stroke = 7f * density
    return try {
      val bitmap = Bitmap.createBitmap(px, px, Bitmap.Config.ARGB_8888)
      val paint =
          Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            style = Paint.Style.STROKE
            strokeWidth = stroke
            strokeCap = Paint.Cap.ROUND
          }
      val inset = stroke / 2f
      val oval = RectF(inset, inset, px - inset, px - inset)
      val canvas = Canvas(bitmap)
      when {
        fraction == null -> canvas.drawOval(oval, paint)
        fraction > 0.0 -> canvas.drawArc(oval, -90f, (360.0 * fraction.coerceAtMost(1.0)).toFloat(), false, paint)
      }
      bitmap
    } catch (e: OutOfMemoryError) {
      null
    }
  }

  fun setText(views: RemoteViews, id: Int, text: String?) {
    if (text.isNullOrEmpty()) {
      views.setViewVisibility(id, View.GONE)
    } else {
      views.setTextViewText(id, text)
      views.setViewVisibility(id, View.VISIBLE)
    }
  }
}
