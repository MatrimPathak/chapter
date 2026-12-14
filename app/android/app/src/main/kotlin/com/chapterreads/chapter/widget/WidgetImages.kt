package com.chapterreads.chapter.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import es.antonborri.home_widget.HomeWidgetPlugin
import java.io.File
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Cover files saved by the app, decoded at the size they're drawn. Widget updates travel
 * between processes with a size limit, so every bitmap is shrunk to what the screen shows,
 * at most twice the density, and covers drop their alpha (RGB_565, half the bytes).
 */
object WidgetImages {

  /** A cover [widthDp] wide, or `null` when there's no file (the monogram shows). */
  fun cover(context: Context, coverKey: String?, widthDp: Float): Bitmap? =
      decode(context, coverKey, widthDp, Bitmap.Config.RGB_565)

  /** The blurred backdrop the app made for [coverKey]; small already, and kept with alpha. */
  fun backdrop(context: Context, coverKey: String?): Bitmap? =
      if (coverKey == null) null
      else decode(context, "backdrop_$coverKey", 96f, Bitmap.Config.ARGB_8888, exactPixels = true)

  private fun decode(
      context: Context,
      key: String?,
      width: Float,
      config: Bitmap.Config,
      exactPixels: Boolean = false,
  ): Bitmap? {
    if (key == null) return null
    val path = HomeWidgetPlugin.getData(context).getString(key, null) ?: return null
    val file = File(path)
    if (!file.isFile) return null
    return try {
      val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
      BitmapFactory.decodeFile(path, bounds)
      if (bounds.outWidth <= 0) return null
      val density = minOf(context.resources.displayMetrics.density, 2f)
      val target = if (exactPixels) width.roundToInt() else (width * density).roundToInt()
      var sample = 1
      while (bounds.outWidth / (sample * 2) >= target) sample *= 2
      val decoded =
          BitmapFactory.decodeFile(
              path,
              BitmapFactory.Options().apply {
                inSampleSize = sample
                inPreferredConfig = config
              },
          ) ?: return null
      if (decoded.width <= target) return decoded
      val height = max(1, (decoded.height * target.toFloat() / decoded.width).roundToInt())
      Bitmap.createScaledBitmap(decoded, target, height, true).also {
        if (it !== decoded) decoded.recycle()
      }
    } catch (e: Exception) {
      null
    } catch (e: OutOfMemoryError) {
      null
    }
  }
}
