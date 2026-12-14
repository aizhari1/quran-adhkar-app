package com.example.quran_adhkar_app

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.graphics.Color
import android.widget.RemoteViews

class PrayerTimesWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, render(context))
    }

    companion object {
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
            val rows = listOf(R.id.prayer_fajr, R.id.prayer_dhuhr, R.id.prayer_asr, R.id.prayer_maghrib, R.id.prayer_isha)
            val city = PrayerSchedule.city(context)
            view.setTextViewText(R.id.prayers_widget_title, if (city.isBlank()) "مواقيت الصلاة" else "مواقيت الصلاة · $city")
            for ((i, entry) in PrayerSchedule.names.entries.withIndex()) {
                val prayer = todayPrayers[entry.key]
                val active = prayer != null && prayer == next
                view.setTextViewText(rows[i], "${entry.value}\n${prayer?.let { PrayerSchedule.timeLabel(it.at) } ?: "–"}")
                view.setTextColor(rows[i], Color.parseColor(if (active) "#EDCB8C" else "#F5EFE1"))
                view.setInt(rows[i], "setBackgroundResource", if (active) R.drawable.prayer_widget_highlight else android.R.color.transparent)
            }
            view.setTextViewText(R.id.prayers_widget_next,
                if (next == null) "افتح التطبيق لتحديث المواقيت"
                else if (PrayerSchedule.dayKey(next.at) != today) "القادمة غدًا: ${next.label} ${PrayerSchedule.timeLabel(next.at)}"
                else "القادمة: ${next.label} ${PrayerSchedule.timeLabel(next.at)}")
            view.setOnClickPendingIntent(R.id.prayers_widget_root, PrayerSchedule.openPrayer(context))
            return view
        }
    }
}
