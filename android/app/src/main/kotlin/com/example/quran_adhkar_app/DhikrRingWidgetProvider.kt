package com.example.quran_adhkar_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * The counter on its own: the dhikr, the day's ring beside the count, and the
 * same gold target. It reads and writes the same store as the counter screen,
 * so a tap here counts there, and it lands without the app being opened.
 */
class DhikrRingWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val prefs = context.getSharedPreferences(DhikrWidgetProvider.PREFS, Context.MODE_PRIVATE)
        when (intent.action) {
            DhikrWidgetProvider.ACTION_COUNT -> {
                DhikrWidgetProvider.rolloverIfNewDay(prefs)
                val target = prefs.number(DhikrWidgetProvider.KEY_TARGET, 0)
                val count = prefs.number(DhikrWidgetProvider.KEY_COUNT, 0)
                // The app has not stored a goal yet: count against the 100 the
                // card shows, as the other counter widget does.
                val goal = if (target > 0) target else 100
                // A finished round starts the next one.
                val next = if (count >= goal) 0 else count + 1
                prefs.edit()
                    .putLong(DhikrWidgetProvider.KEY_TARGET, goal.toLong())
                    .putLong(DhikrWidgetProvider.KEY_COUNT, next.toLong())
                    .apply()
                refreshAll(context)
                DhikrWidgetProvider.refreshAll(context)
            }
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        WidgetSafety.update(
            context, manager, ids, "ذكر — عدّاد",
            fallbackBuilder = { defaults(it) }
        ) { render(context) }
    }

    companion object {
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, DhikrRingWidgetProvider::class.java))
            WidgetSafety.update(
                context, manager, ids, "ذكر — عدّاد",
                fallbackBuilder = { defaults(it) }
            ) { render(context) }
        }

        private fun render(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.dhikr_ring_widget)
            val prefs = context.getSharedPreferences(DhikrWidgetProvider.PREFS, Context.MODE_PRIVATE)
            DhikrWidgetProvider.rolloverIfNewDay(prefs)
            val count = prefs.number(DhikrWidgetProvider.KEY_COUNT, 0)
            val target = prefs.number(DhikrWidgetProvider.KEY_TARGET, 0)
            val text = prefs.getString(DhikrWidgetProvider.KEY_TEXT, null)
            draw(context, views, text ?: "أَسْتَغْفِرُ اللَّهَ", count, if (target > 0) target else 100)
            views.setOnClickPendingIntent(
                R.id.ringRoot,
                PendingIntent.getBroadcast(
                    context,
                    DhikrWidgetProvider.ACTION_COUNT.hashCode(),
                    Intent(context, DhikrRingWidgetProvider::class.java)
                        .setAction(DhikrWidgetProvider.ACTION_COUNT),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
            return views
        }

        private fun draw(
            context: Context, views: RemoteViews, text: String, count: Int, target: Int,
        ) {
            val density = context.resources.displayMetrics.density
            views.setImageViewBitmap(R.id.ringText,
                WidgetText.bitmap(context, text, 19 * density, 0xFFFBF8EE))
            views.setImageViewBitmap(R.id.ringRing,
                Beads.draw(context, count, target, (150 * density).toInt()))
        }

        /// The sebha with nothing stored: the default dhikr, zero of a hundred.
        fun defaults(context: Context): RemoteViews =
            RemoteViews(context.packageName, R.layout.dhikr_ring_widget).apply {
                draw(context, this, "أَسْتَغْفِرُ اللَّهَ", 0, 100)
            }
    }
}
