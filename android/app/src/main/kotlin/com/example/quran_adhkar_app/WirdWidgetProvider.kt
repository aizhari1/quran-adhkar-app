package com.example.quran_adhkar_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.view.View
import android.os.Bundle
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.Calendar

/**
 * The home-screen widget: the next prayer and the next step in the wird, read
 * from the same storage the Flutter side fills. It never computes anything the
 * app would disagree with; if the storage is empty it says so in Arabic rather
 * than showing a blank card.
 */
class WirdWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_NEXT_AYAH) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val pool = ayahPool(prefs.getString(KEY_POOL, null))
            if (pool.isNotEmpty()) {
                val next = (prefs.getInt(KEY_INDEX, 0) + 1) % pool.size
                prefs.edit().putInt(KEY_INDEX, next).apply()
            }
            refreshAll(context)
        }
    }

    override fun onUpdate(
        context: Context,
        manager: AppWidgetManager,
        ids: IntArray
    ) {
        WidgetSafety.update(
            context, manager, ids, "ورد القرآن والأذكار",
            fallbackBuilder = { defaults(it) }
        ) { build(context, manager.getAppWidgetOptions(it)) }
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        WidgetSafety.update(
            context, manager, intArrayOf(id), "ورد القرآن والأذكار",
            fallbackText = null, fallbackReference = null,
            fallbackBuilder = { defaults(it) }
        ) { build(context, options) }
    }

    companion object {
        private const val PREFS = "FlutterSharedPreferences"
        private const val KEY_PRAYERS = "flutter.widget_prayers"
        private const val KEY_WIRD = "flutter.widget_wird"
        private const val KEY_WIRD_DAY = "flutter.widget_wird_day"
        private const val KEY_STREAK = "flutter.streak_wird"
        private const val KEY_POOL = "flutter.ayah_overlay_pool"
        private const val KEY_INDEX = "flutter.widget_ayah_index"
        const val ACTION_NEXT_AYAH = "com.example.quran_adhkar_app.NEXT_WIDGET_AYAH"

        /** Called from the activity so the card is right when he comes back. */
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, WirdWidgetProvider::class.java)
            )
            WidgetSafety.update(
                context, manager, ids, "ورد القرآن والأذكار",
                fallbackBuilder = { defaults(it) }
            ) { build(context, manager.getAppWidgetOptions(it)) }
        }

        /// The card with nothing stored behind it: the three lines the widget
        /// always has, written from constants. A fresh install must not show a
        /// card that asks the user to open the app first.
        fun defaults(context: Context): RemoteViews =
            RemoteViews(context.packageName, R.layout.adhkar_widget).apply {
                setTextViewText(R.id.prayer, "مواقيت الصلاة")
                setTextViewText(R.id.wird, "أذكار الصباح")
                setTextViewText(R.id.streak, "ابدأ سلسلة وردك")
                setViewVisibility(R.id.ayahBox, View.GONE)
                setOnClickPendingIntent(
                    R.id.root,
                    PrayerSchedule.openPrayer(context)
                )
            }

        private fun build(context: Context, options: Bundle): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.adhkar_widget)
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

            views.setTextViewText(
                R.id.prayer,
                nextPrayerLabel(prefs.getString(KEY_PRAYERS, null))
            )
            val day = Calendar.getInstance()
            val dayFormat = SimpleDateFormat("yyyy-MM-dd", Locale.US)
            val today = dayFormat.format(day.time)
            val nextStep = if (prefs.getString(KEY_WIRD_DAY, null) == today) {
                prefs.getString(KEY_WIRD, null)
            } else if (prefs.contains("flutter.wird_plan")) {
                "أذكار الصباح"
            } else null
            views.setTextViewText(R.id.wird, nextStep ?: "افتح التطبيق وابدأ وردك")
            val streak = currentStreak(prefs.getString(KEY_STREAK, null), day, dayFormat)
            views.setTextViewText(R.id.streak, when (streak) {
                0 -> "ابدأ سلسلة وردك"
                1 -> "سلسلة الورد: يوم واحد"
                2 -> "سلسلة الورد: يومان"
                in 3..10 -> "سلسلة الورد: ${arabicDigits(streak.toString())} أيام"
                else -> "سلسلة الورد: ${arabicDigits(streak.toString())} يوم"
            })

            val pool = ayahPool(prefs.getString(KEY_POOL, null))
            // The ayah used to be hidden below 176dp, which is taller than the
            // widget's own minimum: on a normal 4x2 placement it never appeared.
            val showAyah = pool.isNotEmpty()
            views.setViewVisibility(R.id.ayahBox, if (showAyah) View.VISIBLE else View.GONE)
            if (showAyah) {
                val index = Math.floorMod(prefs.getInt(KEY_INDEX, 0), pool.size)
                views.setTextViewText(R.id.ayah, pool[index].first)
                views.setTextViewText(R.id.ayahref, pool[index].second)
                // Tapping the ayah itself brings the next one, so the widget is
                // something to read from rather than a poster.
                val next = PendingIntent.getBroadcast(
                    context,
                    1,
                    Intent(context, WirdWidgetProvider::class.java).apply {
                        action = ACTION_NEXT_AYAH
                    },
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.ayahBox, next)
            }

            val open = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pending = PendingIntent.getActivity(
                context,
                0,
                open,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.root, pending)
            return views
        }

        private fun currentStreak(raw: String?, today: Calendar, format: SimpleDateFormat): Int {
            if (raw.isNullOrBlank()) return 0
            val history = try { JSONObject(raw) } catch (_: Exception) { return 0 }
            val day = today.clone() as Calendar
            fun completed(): Boolean = history.optInt(format.format(day.time)).let { it == 1 || it == 2 }
            if (!completed()) day.add(Calendar.DATE, -1)
            var count = 0
            while (count < history.length() && completed()) {
                count++
                day.add(Calendar.DATE, -1)
            }
            return count
        }

        /** The ayahs the app keeps for the unlock card, as (text, reference). */
        private fun ayahPool(raw: String?): List<Pair<String, String>> {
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


        /** "العصر ٢:٣٧ م" for the next of the five prayers, or a calm fallback. */
        private fun nextPrayerLabel(raw: String?): String {
            if (raw.isNullOrBlank()) return "مواقيت الصلاة"
            return try {
                val array = JSONArray(raw)
                val now = System.currentTimeMillis()
                var bestName: String? = null
                var bestTime = Long.MAX_VALUE
                for (i in 0 until array.length()) {
                    val item = array.getJSONObject(i)
                    val t = item.getLong("t")
                    if (t > now && t < bestTime) {
                        bestTime = t
                        bestName = item.getString("n")
                    }
                }
                if (bestName == null) return "مواقيت الصلاة"
                val cal = Calendar.getInstance().apply { timeInMillis = bestTime }
                val hour = cal.get(Calendar.HOUR).let { if (it == 0) 12 else it }
                val minute = cal.get(Calendar.MINUTE).toString().padStart(2, '0')
                val suffix = if (cal.get(Calendar.AM_PM) == Calendar.AM) "ص" else "م"
                "$bestName ${arabicDigits(hour.toString())}:${arabicDigits(minute)} $suffix"
            } catch (e: Exception) {
                "مواقيت الصلاة"
            }
        }

        private fun arabicDigits(value: String): String {
            val out = StringBuilder()
            for (c in value) {
                out.append(
                    if (c in '0'..'9') ('\u0660' + (c - '0')) else c
                )
            }
            return out.toString()
        }
    }
}
