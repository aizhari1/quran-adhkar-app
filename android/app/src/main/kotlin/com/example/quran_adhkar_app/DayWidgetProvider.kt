package com.example.quran_adhkar_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews

/**
 * The day card: today's name in the calligraphic face, the two dates, and a
 * clock that the launcher keeps ticking on its own — the app is not woken for
 * it. Tapping anywhere opens the app.
 */
class DayWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, render(context))
    }

    companion object {
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, DayWidgetProvider::class.java))
            if (ids.isNotEmpty()) manager.updateAppWidget(ids, render(context))
        }

        private fun render(context: Context): RemoteViews {
            val view = RemoteViews(context.packageName, R.layout.day_widget)
            val line = HijriDate.today(context)
            view.setTextViewText(R.id.day_name, line.weekday)
            view.setTextViewText(R.id.day_greg, line.gregorian)
            view.setTextViewText(R.id.day_hijri, line.hijri)
            view.setOnClickPendingIntent(R.id.day_widget_root, PrayerSchedule.openPrayer(context))
            return view
        }
    }
}
