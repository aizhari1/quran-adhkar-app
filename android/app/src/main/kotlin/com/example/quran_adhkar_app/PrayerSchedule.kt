package com.example.quran_adhkar_app

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

internal object PrayerSchedule {
    data class Entry(val key: String, val label: String, val at: Long)
    val names = linkedMapOf("fajr" to "الفجر", "dhuhr" to "الظهر", "asr" to "العصر", "maghrib" to "المغرب", "isha" to "العشاء")

    /// The six entries the prayer card prints, in the order it prints them:
    /// sunrise rides between fajr and dhuhr, as it does on the home screen.
    val cardLabels = linkedMapOf(
        "fajr" to "الفجر",
        "sunrise" to "الشروق",
        "dhuhr" to "الظهر",
        "asr" to "العصر",
        "maghrib" to "المغرب",
        "isha" to "العشاء"
    )

    fun preferences(context: Context) = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
    fun city(context: Context): String = preferences(context).let { prefs ->
        prefs.getString("flutter.place", null) ?: prefs.getString("flutter.adhkar_times_city", "").orEmpty()
    }
    fun read(context: Context): List<Entry> = try {
        readOrThrow(context)
    } catch (t: Throwable) {
        android.util.Log.w("AthkarAlarms", "prayer schedule unreadable", t)
        emptyList()
    }

    private fun readOrThrow(context: Context): List<Entry> {
        val json = preferences(context).getString("flutter.widget_prayers", null) ?: return emptyList()
        val keys = cardLabels.entries.associate { it.value to it.key }
        return try {
            val arr = JSONArray(json)
            (0 until arr.length()).mapNotNull { i ->
                val obj = arr.optJSONObject(i) ?: return@mapNotNull null
                val label = obj.optString("n")
                val key = keys[label] ?: return@mapNotNull null
                val at = obj.optLong("t", 0)
                if (at <= 0L) null else Entry(key, label, at)
            }.sortedBy { it.at }
        } catch (_: Exception) { emptyList() }
    }
    /// The five prayers, without sunrise. Sunrise is on the card, but it is not
    /// a prayer: no adhan belongs to it and no reminder before it.
    fun prayed(context: Context): List<Entry> = try {
        read(context).filter { names.containsKey(it.key) }
    } catch (t: Throwable) {
        emptyList()
    }

    fun dayKey(at: Long) = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(java.util.Date(at))
    fun timeLabel(at: Long): String {
        val cal = Calendar.getInstance().apply { timeInMillis = at }
        val hour = cal.get(Calendar.HOUR).let { if (it == 0) 12 else it }
        val min = cal.get(Calendar.MINUTE).toString().padStart(2, '0')
        val suffix = if (cal.get(Calendar.AM_PM) == Calendar.AM) "ص" else "م"
        val time = "$hour:$min".map { if (it in '0'..'9') '٠' + (it - '0') else it }.joinToString("")
        return "\u2066$time\u2069 $suffix"
    }
    fun openAyah(context: Context, surah: Int, ayah: Int): PendingIntent =
        PendingIntent.getActivity(context, 7811,
            Intent(context, MainActivity::class.java).apply {
                action = Intent.ACTION_VIEW
                data = Uri.parse("/ayah?surah=$surah&ayah=$ayah")
                putExtra("route", "/ayah?surah=$surah&ayah=$ayah")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            }, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    fun openPrayer(context: Context): PendingIntent = PendingIntent.getActivity(context, 7802,
        Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            data = Uri.parse("/prayer")
            // The path alone is not enough: the app reads the route from the
            // extra, and this is what makes the tap land on the prayer screen.
            putExtra("route", "/prayer")
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
}
