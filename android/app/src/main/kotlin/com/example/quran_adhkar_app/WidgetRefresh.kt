package com.example.quran_adhkar_app

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Asks every placed widget of this app to redraw.
 *
 * A widget keeps the RemoteViews it was last given, so a card placed before an
 * update keeps showing the old card — including an error card — until the
 * launcher asks for a new one. This runs on app start and on leaving the app,
 * so an updated build replaces what is on the screen without the user removing and
 * re-adding anything. Each provider is asked on its own: one that throws must
 * not stop the rest from being refreshed.
 */
object WidgetRefresh {
    private val providers = listOf(
        PrayerTimesWidgetProvider::class.java,
        ArcWidgetProvider::class.java,
        DhikrWidgetProvider::class.java,
        DhikrRingWidgetProvider::class.java,
        DayWidgetProvider::class.java,
        WirdWidgetProvider::class.java,
        AyahWidgetProvider::class.java
    )

    fun all(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        for (provider in providers) {
            try {
                val ids = manager.getAppWidgetIds(ComponentName(context, provider))
                if (ids.isEmpty()) continue
                context.sendBroadcast(
                    Intent(context, provider).apply {
                        action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                        putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                    }
                )
            } catch (t: Throwable) {
                Log.e("AthkarWidget", "refresh failed for ${provider.simpleName}", t)
            }
        }
    }
}
