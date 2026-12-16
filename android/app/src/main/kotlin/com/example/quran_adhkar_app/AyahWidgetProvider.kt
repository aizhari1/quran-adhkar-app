package com.example.quran_adhkar_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.widget.RemoteViews
import org.json.JSONArray

/**
 * The ayah widget on its own: one ayah, its reference, and a tap for the next
 * one. The combined card (prayer + wird + ayah) hides the ayah on small sizes,
 * which left anyone who wanted an ayah widget with nothing, so this one always
 * shows an ayah.
 */
class AyahWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_NEXT) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val size = pool(prefs.getString(KEY_POOL, null)).size
            if (size > 0) {
                val next = Math.floorMod(prefs.getInt(KEY_INDEX, 0) + 1, size)
                prefs.edit().putInt(KEY_INDEX, next).apply()
            }
            refreshAll(context)
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, build(context))
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle
    ) {
        manager.updateAppWidget(id, build(context))
    }

    companion object {
        private const val PREFS = "FlutterSharedPreferences"
        private const val KEY_POOL = "flutter.ayah_overlay_pool"
        private const val KEY_INDEX = "flutter.widget_ayah_index"
        private const val KEY_TEXT = "flutter.ayah_overlay_text"
        private const val KEY_REF = "flutter.ayah_overlay_ref"
        const val ACTION_NEXT = "com.example.quran_adhkar_app.NEXT_AYAH_WIDGET"

        /// The ayah the widget is currently showing, as an in-app route.
        fun routeOf(context: Context): String? {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val items = pool(prefs.getString(KEY_POOL, null))
            if (items.isEmpty()) return null
            val index = Math.floorMod(prefs.getInt(KEY_INDEX, 0), items.size)
            val ref = items[index].second
            val parts = ref.split(":")
            if (parts.size != 2) return null
            val surah = parts[0].trim().toIntOrNull() ?: return null
            val ayah = parts[1].trim().toIntOrNull() ?: return null
            return "/ayah?surah=$surah&ayah=$ayah"
        }

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, AyahWidgetProvider::class.java)
            )
            for (id in ids) manager.updateAppWidget(id, build(context))
        }

        private fun build(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.ayah_widget)
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val items = pool(prefs.getString(KEY_POOL, null))
            val text: String
            val reference: String
            if (items.isNotEmpty()) {
                val index = Math.floorMod(prefs.getInt(KEY_INDEX, 0), items.size)
                text = items[index].first
                reference = items[index].second
            } else {
                // The app has not filled the pool yet: show the opening line
                // rather than an empty card.
                text = prefs.getString(KEY_TEXT, null) ?: "وَقُل رَّبِّ زِدْنِي عِلْمًا"
                reference = prefs.getString(KEY_REF, null) ?: "طه ١١٤"
            }
            views.setTextViewText(R.id.ayah, text)
            views.setTextViewText(R.id.ayahref, reference)

            val next = PendingIntent.getBroadcast(
                context,
                2,
                Intent(context, AyahWidgetProvider::class.java).apply { action = ACTION_NEXT },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.ayahroot, next)

            val open = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                // Tapping the reference opens that ayah, not the mushaf page and
                // not Home: the app needs to be told which ayah it is.
                routeOf(context)?.let { putExtra("route", it) }
            }
            val pending = PendingIntent.getActivity(
                context,
                3,
                open,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.ayahref, pending)

            // Listening needs the app: Android cannot start the recitation from
            // a widget, so this opens the ayah with play=1 and the screen
            // starts it there. A control that did nothing would be worse.
            val listen = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                routeOf(context)?.let { putExtra("route", "$it&play=1") }
            }
            views.setOnClickPendingIntent(
                R.id.ayahlisten,
                PendingIntent.getActivity(
                    context,
                    4,
                    listen,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
            return views
        }

        private fun pool(raw: String?): List<Pair<String, String>> {
            if (raw.isNullOrBlank()) return emptyList()
            return try {
                val array = JSONArray(raw)
                val out = ArrayList<Pair<String, String>>()
                for (i in 0 until array.length()) {
                    val item = array.getJSONObject(i)
                    out.add(item.getString("t") to item.getString("r"))
                }
                out
            } catch (_: Exception) {
                emptyList()
            }
        }
    }
}
