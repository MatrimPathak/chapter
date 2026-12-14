package com.chapterreads.chapter.widget

import android.content.Context
import android.content.res.ColorStateList
import android.content.res.Configuration
import android.graphics.Color
import android.os.Build
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONObject

/**
 * The colour roles the widgets draw with (Dart `widgetColors`): card, paper, line, ink,
 * inkMuted, accent, onAccent, muted. One set for light and one for dark.
 */
data class WidgetColors(
    val card: Int,
    val paper: Int,
    val line: Int,
    val ink: Int,
    val inkMuted: Int,
    val accent: Int,
    val onAccent: Int,
    val muted: Int,
) {
  companion object {
    fun parse(j: JSONObject, fallback: WidgetColors) =
        WidgetColors(
            card = j.optInt("card", fallback.card),
            paper = j.optInt("paper", fallback.paper),
            line = j.optInt("line", fallback.line),
            ink = j.optInt("ink", fallback.ink),
            inkMuted = j.optInt("inkMuted", fallback.inkMuted),
            accent = j.optInt("accent", fallback.accent),
            onAccent = j.optInt("onAccent", fallback.onAccent),
            muted = j.optInt("muted", fallback.muted),
        )
  }
}

/** Light and dark colours for one card. */
data class WidgetPalette(val light: WidgetColors, val dark: WidgetColors) {
  companion object {
    // ChapterColors.light and .dark (chapter_colors.dart). Checked against the Dart
    // tokens by test/features/home_widget/widget_colors_test.dart.
    val LIGHT =
        WidgetColors(
            card = 0xFFFFFFFF.toInt(),
            paper = 0xFFFCF9F8.toInt(),
            line = 0xFFC2C8C2.toInt(),
            ink = 0xFF1B1C1C.toInt(),
            inkMuted = 0xFF424843.toInt(),
            accent = 0xFF294335.toInt(),
            onAccent = 0xFFFFFFFF.toInt(),
            muted = 0xFFEAE7E7.toInt(),
        )
    val DARK =
        WidgetColors(
            card = 0xFF1B1E1B.toInt(),
            paper = 0xFF131513.toInt(),
            line = 0xFF424843.toInt(),
            ink = 0xFFE7E4DF.toInt(),
            inkMuted = 0xFFC2C8C2.toInt(),
            accent = 0xFFB0CEBA.toInt(),
            onAccent = 0xFF052013.toInt(),
            muted = 0xFF353835.toInt(),
        )

    /** ChapterColors.light/.dark coverPlaceholders, for monogram covers. */
    val PLACEHOLDERS_LIGHT =
        intArrayOf(0xFFD9E7D0.toInt(), 0xFFCBEAD5.toInt(), 0xFFFFDBCF.toInt(), 0xFFE4E2E1.toInt(), 0xFFBDCBB5.toInt())
    val PLACEHOLDERS_DARK =
        intArrayOf(0xFF3E4A39.toInt(), 0xFF324C3D.toInt(), 0xFF703720.toInt(), 0xFF353835.toInt(), 0xFF4D5948.toInt())

    val BASE = WidgetPalette(LIGHT, DARK)

    /** The cover's own colours (saved by the app beside the cover), or the base palette. */
    fun forCover(context: Context, coverKey: String?): WidgetPalette {
      if (coverKey == null) return BASE
      val raw = HomeWidgetPlugin.getData(context).getString("colors_$coverKey", null) ?: return BASE
      return try {
        val j = JSONObject(raw)
        WidgetPalette(
            WidgetColors.parse(j.getJSONObject("light"), LIGHT),
            WidgetColors.parse(j.getJSONObject("dark"), DARK),
        )
      } catch (e: Exception) {
        BASE
      }
    }
  }
}

/** [color] with [alpha] (0–1). */
fun withAlpha(color: Int, alpha: Double): Int =
    Color.argb((alpha * 255).toInt(), Color.red(color), Color.green(color), Color.blue(color))

fun isNight(context: Context): Boolean =
    context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK ==
        Configuration.UI_MODE_NIGHT_YES

/**
 * Sets a colour that follows the system's light or dark mode. Android 12+ keeps both in
 * the widget, so it switches with the system; before, the current mode's is used until
 * the next update.
 */
fun RemoteViews.setDayNightColor(
    context: Context,
    viewId: Int,
    method: String,
    light: Int,
    dark: Int,
) {
  if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
    setColorInt(viewId, method, light, dark)
  } else {
    setInt(viewId, method, if (isNight(context)) dark else light)
  }
}

/** As [setDayNightColor], for methods taking a [ColorStateList] (Android 12+ only). */
fun RemoteViews.setDayNightTint(viewId: Int, method: String, light: Int, dark: Int) {
  if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
    setColorStateList(viewId, method, ColorStateList.valueOf(light), ColorStateList.valueOf(dark))
  }
}

fun RemoteViews.textColor(context: Context, viewId: Int, palette: WidgetPalette, pick: (WidgetColors) -> Int) =
    setDayNightColor(context, viewId, "setTextColor", pick(palette.light), pick(palette.dark))

/** Tints a white shape in an ImageView (works on every Android version). */
fun RemoteViews.fill(context: Context, viewId: Int, palette: WidgetPalette, pick: (WidgetColors) -> Int) =
    setDayNightColor(context, viewId, "setColorFilter", pick(palette.light), pick(palette.dark))

/** A ChapterProgressBar in the palette's accent over its muted track. */
fun RemoteViews.progressColors(viewId: Int, palette: WidgetPalette) {
  setDayNightTint(viewId, "setProgressTintList", palette.light.accent, palette.dark.accent)
  setDayNightTint(viewId, "setProgressBackgroundTintList", palette.light.muted, palette.dark.muted)
}
