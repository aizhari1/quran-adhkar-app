package com.example.quran_adhkar_app

import android.content.Context
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.time.LocalDate
import java.time.chrono.HijrahDate
import java.time.temporal.ChronoField
import java.util.Calendar
import java.util.Locale

/**
 * The date the home-screen widgets print.
 *
 * The app already asks the Umm al-Qura calendar for the Hijri screen, and it
 * writes the next two months of answers into the shared store this class reads
 * ([KEY]). Reading that map first means the widget and the calendar screen can
 * never disagree about the day. Only when the map has run out does this fall
 * back to the platform's own Umm al-Qura calendar, and [Line.fromApp] says
 * which one answered so a caller can stay quiet instead of printing a date it
 * cannot stand behind.
 */
object HijriDate {
    private const val PREFS = "FlutterSharedPreferences"
    private const val KEY = "flutter.hijri_days"

    private val hijriMonths = listOf(
        "محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة",
        "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"
    )
    private val weekdays = listOf(
        "الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"
    )
    private val gregMonths = listOf(
        "يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو",
        "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"
    )

    data class Line(
        val weekday: String,
        val hijri: String,
        val gregorian: String,
        val fromApp: Boolean,
    )

    fun arabic(value: Int): String {
        val digits = charArrayOf('٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩')
        return value.toString().map { digits[it - '0'] }.joinToString("")
    }

    fun dayKey(now: Calendar): String =
        SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now.time)

    fun today(context: Context): Line {
        val now = Calendar.getInstance()
        return cached(context, dayKey(now)) ?: computed(now)
    }

    private fun cached(context: Context, day: String): Line? = try {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY, null)
        val entry = if (raw.isNullOrBlank()) null else JSONObject(raw).optJSONObject(day)
        if (entry == null) {
            null
        } else {
            Line(
                weekday = entry.optString("w"),
                hijri = entry.optString("h"),
                gregorian = entry.optString("g"),
                fromApp = true,
            )
        }
    } catch (_: Throwable) {
        null
    }

    private fun computed(now: Calendar): Line {
        val weekday = weekdays[(now.get(Calendar.DAY_OF_WEEK) - 1).coerceIn(0, 6)]
        val gregorian = "${arabic(now.get(Calendar.DAY_OF_MONTH))} " +
            "${gregMonths[now.get(Calendar.MONTH)]} ${arabic(now.get(Calendar.YEAR))}"
        val hijri = try {
            val date = HijrahDate.from(LocalDate.now())
            "${arabic(date.get(ChronoField.DAY_OF_MONTH))} " +
                "${hijriMonths[date.get(ChronoField.MONTH_OF_YEAR) - 1]} " +
                "${arabic(date.get(ChronoField.YEAR))} ه"
        } catch (_: Throwable) {
            ""
        }
        return Line(weekday = weekday, hijri = hijri, gregorian = gregorian, fromApp = false)
    }
}
