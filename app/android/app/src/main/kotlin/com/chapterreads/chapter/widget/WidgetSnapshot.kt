package com.chapterreads.chapter.widget

import android.content.Context
import android.content.SharedPreferences
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject

/**
 * The snapshot the app writes for the widgets (docs/10 §5.1; Dart `WidgetSnapshot`).
 * Widgets read only this and the files it names: never the database, never the network.
 * Storage keys match `WidgetStorageKeys` in `home_widget_store.dart`.
 */
data class WidgetSnapshot(
    val defaultTimerMin: Int,
    val reading: List<WidgetBook>,
    val moreReading: Int,
    val shelves: List<WidgetShelf>,
    val session: WidgetSession? = null,
    val goals: List<WidgetGoal> = emptyList(),
    /** The reader's `YYYY-MM-DD` the goals' numbers are for (docs/10 §11.4). */
    val goalsDay: String? = null,
) {
  companion object {
    const val KEY_SNAPSHOT = "chapter_snapshot"
    private const val VERSION = 1

    /** The stored snapshot, or `null` when signed out, never written, or unreadable. */
    fun load(context: Context): WidgetSnapshot? = load(HomeWidgetPlugin.getData(context))

    fun load(prefs: SharedPreferences): WidgetSnapshot? {
      val raw = prefs.getString(KEY_SNAPSHOT, null) ?: return null
      return try {
        parse(JSONObject(raw))
      } catch (e: Exception) {
        null
      }
    }

    fun parse(json: JSONObject): WidgetSnapshot? {
      // A newer app may write a shape this code doesn't know: show nothing rather than guess.
      if (json.optInt("version", 0) != VERSION) return null
      return WidgetSnapshot(
          defaultTimerMin = json.optInt("defaultTimerMin", 30),
          reading = json.optJSONArray("reading").objects().map(WidgetBook::parse),
          moreReading = json.optInt("moreReading", 0),
          shelves = json.optJSONArray("shelves").objects().map(WidgetShelf::parse),
          session = json.optJSONObject("session")?.let(WidgetSession::parse),
          goals = json.optJSONArray("goals").objects().map(WidgetGoal::parse),
          goalsDay = json.optStringOrNull("goalsDay"),
      )
    }
  }
}

/**
 * The live reading session (Dart `WidgetSession`). The widget counts down to [endsAtMs]
 * itself (TD-29: from timestamps, never a ticking counter), so it stays right with Chapter
 * closed and after a restart.
 */
data class WidgetSession(
    val workId: String,
    val state: String,
    val plannedSec: Int,
    val remainingSec: Int,
    val endsAtMs: Long?,
    val title: String?,
    val coverKey: String?,
    val squareCover: Boolean,
) {
  enum class Shown { RUNNING, PAUSED, ENDED }

  /** What to show at [nowMs]: a running session past its end has ended, whatever is stored. */
  fun shown(nowMs: Long): Shown =
      when (state) {
        "running" -> if (endsAtMs == null || endsAtMs <= nowMs) Shown.ENDED else Shown.RUNNING
        "paused" -> Shown.PAUSED
        else -> Shown.ENDED
      }

  companion object {
    fun parse(j: JSONObject) =
        WidgetSession(
            workId = j.getString("workId"),
            state = j.optString("state"),
            plannedSec = j.optInt("plannedSec"),
            remainingSec = j.optInt("remainingSec"),
            endsAtMs = if (j.isNull("endsAtMs")) null else j.optLong("endsAtMs"),
            title = j.optStringOrNull("title"),
            coverKey = j.optStringOrNull("coverKey"),
            squareCover = j.optBoolean("squareCover"),
        )
  }
}

/**
 * A reading goal (Dart `WidgetGoal`), its texts already in the reader's language: the
 * Goals screen's own words. [shownOn] turns it into what a given day shows, so the widget
 * is right after midnight without Chapter (docs/10 §11.4).
 */
data class WidgetGoal(
    val id: String,
    val daily: Boolean,
    val start: String,
    val end: String,
    val fraction: Double,
    val value: String,
    val period: String,
    val nextValue: String?,
    val nextPeriod: String?,
    val laterPeriod: String?,
) {
  data class Shown(val fraction: Double, val value: String, val period: String)

  /**
   * What [today] shows for numbers written on [day] (both `YYYY-MM-DD`), or `null` when
   * the goal hasn't started or has ended by then. A daily goal on a later day starts at
   * nothing; its streak lasts one day only if the day before counted.
   */
  fun shownOn(today: String, day: String?): Shown? {
    if (today < start || today > end) return null
    val later = if (day == null) 0L else daysBetween(day, today)
    if (!daily || later <= 0L || nextValue == null) return Shown(fraction, value, period)
    val line = if (later == 1L) nextPeriod else laterPeriod
    return Shown(0.0, nextValue, line ?: period)
  }

  companion object {
    fun parse(j: JSONObject) =
        WidgetGoal(
            id = j.getString("id"),
            daily = j.optBoolean("daily"),
            start = j.optString("start"),
            end = j.optString("end"),
            fraction = j.optDouble("fraction", 0.0).coerceIn(0.0, 1.0),
            value = j.optString("value"),
            period = j.optString("period"),
            nextValue = j.optStringOrNull("nextValue"),
            nextPeriod = j.optStringOrNull("nextPeriod"),
            laterPeriod = j.optStringOrNull("laterPeriod"),
        )

    /** The phone's local date, as the app's `StatsEngine.dayOf` writes it. */
    fun today(): String = java.time.LocalDate.now().toString()

    private fun daysBetween(from: String, to: String): Long =
        try {
          java.time.temporal.ChronoUnit.DAYS.between(
              java.time.LocalDate.parse(from),
              java.time.LocalDate.parse(to),
          )
        } catch (e: Exception) {
          0L
        }
  }
}

data class WidgetBook(
    val workId: String,
    val title: String,
    val author: String?,
    val coverKey: String?,
    val squareCover: Boolean,
    val progress: Double?,
    val progressLabel: String,
    val isApproximate: Boolean,
    val seriesBadge: String?,
    val editions: List<WidgetEdition>,
    val monogram: Int,
) {
  companion object {
    fun parse(j: JSONObject) =
        WidgetBook(
            workId = j.getString("workId"),
            title = j.optString("title"),
            author = j.optStringOrNull("author"),
            coverKey = j.optStringOrNull("coverKey"),
            squareCover = j.optBoolean("squareCover"),
            progress = if (j.isNull("progress")) null else j.optDouble("progress"),
            progressLabel = j.optString("progressLabel"),
            isApproximate = j.optBoolean("isApproximate"),
            seriesBadge = j.optStringOrNull("seriesBadge"),
            editions = j.optJSONArray("editions").objects().map(WidgetEdition::parse),
            monogram = j.optInt("monogram"),
        )
  }
}

data class WidgetEdition(
    val label: String,
    val detail: String?,
    val fraction: Double,
    val percentLabel: String,
) {
  /** "Paperback (200/400)", as `_EditionRow` names it. */
  val name: String
    get() = if (detail == null) label else "$label ($detail)"

  companion object {
    fun parse(j: JSONObject) =
        WidgetEdition(
            label = j.optString("label"),
            detail = j.optStringOrNull("detail"),
            fraction = j.optDouble("fraction", 0.0),
            percentLabel = j.optString("percentLabel"),
        )
  }
}

data class WidgetShelf(
    val id: String,
    val name: String,
    val total: Int,
    val books: List<WidgetShelfBook>,
) {
  companion object {
    fun parse(j: JSONObject) =
        WidgetShelf(
            id = j.getString("id"),
            name = j.optString("name"),
            total = j.optInt("total"),
            books = j.optJSONArray("books").objects().map(WidgetShelfBook::parse),
        )
  }
}

data class WidgetShelfBook(
    val workId: String,
    val title: String,
    val coverKey: String?,
    val monogram: Int,
    val seriesBadge: String?,
) {
  companion object {
    fun parse(j: JSONObject) =
        WidgetShelfBook(
            workId = j.getString("workId"),
            title = j.optString("title"),
            coverKey = j.optStringOrNull("coverKey"),
            monogram = j.optInt("monogram"),
            seriesBadge = j.optStringOrNull("seriesBadge"),
        )
  }
}

private fun JSONArray?.objects(): List<JSONObject> =
    if (this == null) emptyList() else (0 until length()).mapNotNull { optJSONObject(it) }

private fun JSONObject.optStringOrNull(key: String): String? =
    if (isNull(key)) null else optString(key).takeIf { it.isNotEmpty() }
