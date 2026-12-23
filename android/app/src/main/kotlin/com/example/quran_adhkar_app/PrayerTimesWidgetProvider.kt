package com.example.quran_adhkar_app

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.graphics.Color
import android.widget.RemoteViews

/**
 * The prayer card, shaped like the one on the home screen: the two dates, the
 * day's name in the calligraphic face, then the five prayers with the next one
 * washed in gold. Times come from the schedule the app already wrote, so the
 * card keeps working while the app is closed; it refreshes on the half hour and
 * whenever the app itself refreshes.
 */
class PrayerTimesWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, render(context))
    }

    companion object {
        private val cells = listOf(
            R.id.prayer_cell_fajr, R.id.prayer_cell_dhuhr, R.id.prayer_cell_asr,
            R.id.prayer_cell_maghrib, R.id.prayer_cell_isha
        )
        private val names = listOf(
            R.id.prayer_fajr, R.id.prayer_dhuhr, R.id.prayer_asr,
            R.id.prayer_maghrib, R.id.prayer_isha
        )
        private val times = listOf(
            R.id.prayer_fajr_time, R.id.prayer_dhuhr_time, R.id.prayer_asr_time,
            R.id.prayer_maghrib_time, R.id.prayer_isha_time
        )

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, PrayerTimesWidgetProvider::class.java))
            if (ids.isNotEmpty()) manager.updateAppWidget(ids, render(context))
        }

        private fun render(context: Context): RemoteViews {
            val view = RemoteViews(context.packageName, R.layout.prayer_times_widget)
            val now = System.currentTimeMillis()
            val prayers = PrayerSchedule.read(context)
            val today = PrayerSchedule.dayKey(now)
            val todayPrayers = prayers.filter { PrayerSchedule.dayKey(it.at) == today }.associateBy { it.key }
            val next = prayers.firstOrNull { it.at > now }

            val date = HijriDate.today(context)
            view.setTextViewText(R.id.prayers_widget_hijri, date.hijri)
            view.setTextViewText(R.id.prayers_widget_greg, date.gregorian)
            view.setTextViewText(R.id.prayers_widget_day, date.weekday)

            val active = Color.parseColor("#E7C77E")
            val plain = Color.parseColor("#F8FAF0")
            val plainLabel = Color.parseColor("#C9CFBB")
            for ((i, entry) in PrayerSchedule.names.entries.withIndex()) {
                val prayer = todayPrayers[entry.key]
                val isNext = prayer != null && prayer == next
                view.setTextViewText(names[i], entry.value)
                view.setTextViewText(
                    times[i],
                    prayer?.let { PrayerSchedule.timeLabel(it.at) } ?: "–"
                )
                view.setTextColor(names[i], if (isNext) active else plainLabel)
                view.setTextColor(times[i], if (isNext) active else plain)
                view.setInt(
                    cells[i], "setBackgroundResource",
                    if (isNext) R.drawable.widget_chip_next else android.R.color.transparent
                )
            }
            view.setTextViewText(
                R.id.prayers_widget_next,
                if (next == null) "افتح التطبيق لتحديث المواقيت"
                else if (PrayerSchedule.dayKey(next.at) != today) "القادمة غدًا: ${next.label} ${PrayerSchedule.timeLabel(next.at)}"
                else "القادمة: ${next.label} ${PrayerSchedule.timeLabel(next.at)}"
            )
            view.setOnClickPendingIntent(R.id.prayers_widget_root, PrayerSchedule.openPrayer(context))
            return view
        }
    }
}
