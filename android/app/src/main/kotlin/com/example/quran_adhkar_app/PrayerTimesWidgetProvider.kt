package com.example.quran_adhkar_app

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.graphics.Color
import android.widget.RemoteViews

/**
 * The prayer card, shaped like the card on the home screen: the two dates on
 * top, the day's name as the hero, then the six entries of the day — sunrise
 * among them — in two rows of three, with the next one's mark filled.
 *
 * The times come from the schedule the app already wrote, so the card keeps
 * working while the app is closed; it refreshes on the half hour and whenever
 * the app itself refreshes.
 */
class PrayerTimesWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        WidgetSafety.update(
            context, manager, ids, "مواقيت الصلاة",
            fallbackBuilder = { defaults(it) }
        ) { render(context) }
    }

    companion object {
        private val order = listOf("fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha")
        private val nameIds = listOf(
            R.id.prayer_fajr, R.id.prayer_sunrise, R.id.prayer_dhuhr,
            R.id.prayer_asr, R.id.prayer_maghrib, R.id.prayer_isha
        )
        private val timeIds = listOf(
            R.id.prayer_fajr_time, R.id.prayer_sunrise_time, R.id.prayer_dhuhr_time,
            R.id.prayer_asr_time, R.id.prayer_maghrib_time, R.id.prayer_isha_time
        )
        private val dotIds = listOf(
            R.id.prayer_fajr_dot, R.id.prayer_sunrise_dot, R.id.prayer_dhuhr_dot,
            R.id.prayer_asr_dot, R.id.prayer_maghrib_dot, R.id.prayer_isha_dot
        )

        fun refreshAll(context: Context) {
            ArcWidgetProvider.refreshAll(context)
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, PrayerTimesWidgetProvider::class.java))
            WidgetSafety.update(
                context, manager, ids, "مواقيت الصلاة",
                fallbackBuilder = { defaults(it) }
            ) { render(context) }
        }

        private fun render(context: Context): RemoteViews {
            val view = RemoteViews(context.packageName, R.layout.prayer_times_widget)
            view.setFloat(R.id.prayer_bg, "setAlpha", 0.86f)
            val now = System.currentTimeMillis()
            val prayers = PrayerSchedule.read(context)
            val today = PrayerSchedule.dayKey(now)
            val todayPrayers = prayers.filter { PrayerSchedule.dayKey(it.at) == today }.associateBy { it.key }
            val next = prayers.firstOrNull { it.at > now }

            val date = HijriDate.today(context)
            view.setTextViewText(R.id.prayers_widget_hijri, date.hijri)
            view.setTextViewText(R.id.prayers_widget_greg, date.gregorian)
            view.setImageViewBitmap(R.id.prayers_widget_day,
                WidgetText.bitmap(context, date.weekday, 96f, 0xFFFBF8EE))

            val active = Color.parseColor("#E7C77E")
            val plainTime = Color.parseColor("#FBF8EE")
            val plainName = Color.parseColor("#D8DCCB")
            for ((i, key) in order.withIndex()) {
                val prayer = todayPrayers[key]
                val isNext = prayer != null && prayer == next
                view.setTextViewText(nameIds[i], PrayerSchedule.cardLabels[key] ?: "")
                view.setTextViewText(
                    timeIds[i],
                    prayer?.let { PrayerSchedule.timeLabel(it.at) } ?: "–"
                )
                view.setTextColor(nameIds[i], if (isNext) active else plainName)
                view.setTextColor(timeIds[i], if (isNext) active else plainTime)
                view.setImageViewResource(
                    dotIds[i],
                    if (isNext) R.drawable.w_dot_on else R.drawable.w_dot_off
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

        /// The six prayers with no times behind them: the card still reads as
        /// the prayer card, and says plainly that the times are not in yet.
        fun defaults(context: Context): RemoteViews =
            RemoteViews(context.packageName, R.layout.prayer_times_widget).apply {
                setTextViewText(R.id.prayers_widget_hijri, "")
                setTextViewText(R.id.prayers_widget_greg, "")
                setImageViewBitmap(R.id.prayers_widget_day,
                    WidgetText.bitmap(context, "—", 96f, 0xFFFBF8EE))
                setFloat(R.id.prayer_bg, "setAlpha", 0.86f)
                for ((i, key) in order.withIndex()) {
                    setTextViewText(nameIds[i], PrayerSchedule.cardLabels[key] ?: "")
                    setTextViewText(timeIds[i], "–")
                    setImageViewResource(dotIds[i], R.drawable.w_dot_off)
                }
                setTextViewText(
                    R.id.prayers_widget_next,
                    "افتح التطبيق لتحديث المواقيت"
                )
                setOnClickPendingIntent(
                    R.id.prayers_widget_root,
                    PrayerSchedule.openPrayer(context)
                )
            }
    }
}
