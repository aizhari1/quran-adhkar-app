package com.example.quran_adhkar_app

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.os.Bundle
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import java.util.Calendar

/**
 * The clock card: the time as the hero (the launcher ticks it, the app is not
 * woken), the month and the day's number in a gold disc, the weekday on a pill,
 * and the Hijri day underneath. Tapping anywhere opens the app.
 *
 * When the launcher gives it a narrow cell the clock steps down and the two
 * small lines go, because a 54sp time and a 46dp disc cannot share 176dp.
 */
class DayWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        WidgetSafety.update(
            context, manager, ids, "اليوم والتاريخ",
            fallbackBuilder = { defaults(it) }
        ) { render(context, it) }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle
    ) {
        WidgetSafety.update(
            context, manager, intArrayOf(id), "اليوم والتاريخ",
            fallbackText = null, fallbackReference = null,
            fallbackBuilder = { defaults(it) }
        ) { render(context, id) }
    }

    companion object {
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, DayWidgetProvider::class.java))
            WidgetSafety.update(
            context, manager, ids, "اليوم والتاريخ",
            fallbackBuilder = { defaults(it) }
        ) { render(context, it) }
        }

        private val months = listOf(
            "يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو",
            "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"
        )

        private fun render(context: Context, id: Int): RemoteViews {
            val view = RemoteViews(context.packageName, R.layout.day_widget)
            // Translucent card: the wallpaper reads through it, the gold stays solid.
            view.setFloat(R.id.day_bg, "setAlpha", 0.86f)
            val line = HijriDate.today(context)
            val now = Calendar.getInstance()
            view.setTextViewText(R.id.day_month, months[now.get(Calendar.MONTH)])
            view.setTextViewText(R.id.day_number, HijriDate.arabic(now.get(Calendar.DAY_OF_MONTH)))
            view.setImageViewBitmap(R.id.day_weekday,
                WidgetText.bitmap(context, "اليوم ${line.weekday}", 44f, 0xFFF3EEE1))
            view.setTextViewText(R.id.day_hijri, line.hijri)

            val options = AppWidgetManager.getInstance(context).getAppWidgetOptions(id)
            val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250)
            val compact = minWidth < 220
            view.setTextViewTextSize(
                R.id.day_clock,
                TypedValue.COMPLEX_UNIT_SP,
                if (compact) 34f else 54f
            )
            view.setViewVisibility(R.id.day_hijri, if (compact) View.GONE else View.VISIBLE)
            view.setViewVisibility(R.id.day_month, if (compact) View.GONE else View.VISIBLE)

            view.setOnClickPendingIntent(R.id.day_widget_root, PrayerSchedule.openPrayer(context))
            return view
        }

        /// The card with nothing stored: the clock draws itself, the two dates
        /// are left blank rather than wrong.
        fun defaults(context: Context): RemoteViews =
            RemoteViews(context.packageName, R.layout.day_widget).apply {
                setTextViewText(R.id.day_hijri, "")
                setTextViewText(R.id.day_month, "")
                setTextViewText(R.id.day_number, "")
                setImageViewBitmap(R.id.day_weekday,
                    WidgetText.bitmap(context, "", 44f, 0xFFF3EEE1))
            }
    }
}
