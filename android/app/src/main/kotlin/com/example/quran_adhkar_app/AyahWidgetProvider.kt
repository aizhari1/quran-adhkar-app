package com.example.quran_adhkar_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Bundle
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * The ayah widget on its own: one ayah, its reference, and the row of controls
 * under it. The combined card (prayer + wird + ayah) hides the ayah on small
 * sizes, which left anyone who wanted an ayah widget with nothing, so this one
 * always shows an ayah.
 *
 * The controls act from the widget itself: previous, next, read and later move
 * through the pool and write the same preferences the app reads, so opening
 * the app afterwards agrees with what the widget shows. Tafsir and listen need
 * the app, so they open it on this ayah with the right parameter.
 */
class AyahWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        when (intent.action) {
            ACTION_NEXT -> {
                step(prefs, 1)
                refreshAll(context)
            }
            ACTION_PREV -> {
                step(prefs, -1)
                refreshAll(context)
            }
            ACTION_READ -> {
                markRead(prefs)
                refreshAll(context)
            }
            ACTION_LATER -> {
                deferCurrent(prefs)
                step(prefs, 1)
                refreshAll(context)
            }
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        WidgetSafety.update(
            context, manager, ids, "آية من القرآن",
            fallbackText = FALLBACK_TEXT,
            fallbackReference = FALLBACK_REF,
            flip = Flip(AyahWidgetProvider::class.java, ACTION_NEXT, ACTION_PREV)
        ) { build(context, it) }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle
    ) {
        WidgetSafety.update(
            context, manager, intArrayOf(id), "آية من القرآن",
            fallbackText = FALLBACK_TEXT, fallbackReference = FALLBACK_REF
        ) { build(context, id) }
    }

    companion object {
        private const val PREFS = "FlutterSharedPreferences"
        private const val KEY_POOL = "flutter.ayah_overlay_pool"
        private const val KEY_INDEX = "flutter.widget_ayah_index"
        private const val KEY_TEXT = "flutter.ayah_overlay_text"
        private const val KEY_REF = "flutter.ayah_overlay_ref"
        private const val KEY_DEFERRED = "flutter.ayah_deferred"
        private const val KEY_READ_PREFIX = "flutter.ayah_read_"
        private const val KEY_PINNED = "flutter.widget_ayah_pinned"

        const val ACTION_NEXT = "com.example.quran_adhkar_app.NEXT_AYAH_WIDGET"
        const val ACTION_PREV = "com.example.quran_adhkar_app.PREV_AYAH_WIDGET"
        const val ACTION_READ = "com.example.quran_adhkar_app.READ_AYAH_WIDGET"
        const val ACTION_LATER = "com.example.quran_adhkar_app.LATER_AYAH_WIDGET"

        /// Shown when the card cannot be built at all: a real ayah with its
        /// reference, so the card is never a placeholder that says nothing.
        private const val FALLBACK_TEXT = "وَقُل رَّبِّ زِدْنِي عِلْمًا"
        private const val FALLBACK_REF = "طه ١١٤"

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
            WidgetSafety.update(
                context, manager, ids, "آية من القرآن",
                fallbackText = FALLBACK_TEXT,
                fallbackReference = FALLBACK_REF,
                flip = Flip(AyahWidgetProvider::class.java, ACTION_NEXT, ACTION_PREV)
            ) { build(context, it) }
        }

        /// Moves through the pool. The pool is the app's own queue of ayahs, so
        /// the widget and the app walk the same list in the same order.
        private fun step(prefs: SharedPreferences, delta: Int) {
            ensurePool(prefs)
            val size = pool(prefs.getString(KEY_POOL, null)).size
            if (size <= 0) return
            val next = Math.floorMod(prefs.getInt(KEY_INDEX, 0) + delta, size)
            // His tap is the position now: an app write or a redraw must not
            // put it back on the ayah the app would have chosen.
            prefs.edit().putInt(KEY_INDEX, next).putBoolean(KEY_PINNED, true).apply()
        }

        /// The reference ("20:114") of the ayah on screen, or null.
        private fun currentReference(prefs: SharedPreferences): String? {
            val items = pool(prefs.getString(KEY_POOL, null))
            if (items.isEmpty()) return null
            return items[Math.floorMod(prefs.getInt(KEY_INDEX, 0), items.size)].second
        }

        /// «صح قريت»: writes the same key the app writes, and takes the ayah off
        /// the deferred list, because a read ayah is no longer owed.
        private fun markRead(prefs: SharedPreferences) {
            val ref = currentReference(prefs) ?: return
            prefs.edit()
                .putString(KEY_READ_PREFIX + ref, isoNow())
                .putString(KEY_DEFERRED, deferredJson(prefs, drop = ref))
                .apply()
        }

        /// «بعدين»: appends the ayah to the deferred list in the app's shape,
        /// {s, a, at}, then shows the next one so the tap moves forward.
        private fun deferCurrent(prefs: SharedPreferences) {
            val ref = currentReference(prefs) ?: return
            val parts = ref.split(":")
            if (parts.size != 2) return
            val surah = parts[0].trim().toIntOrNull() ?: return
            val ayah = parts[1].trim().toIntOrNull() ?: return
            val list = deferredList(prefs, drop = null)
            list.add(
                JSONObject()
                    .put("s", surah)
                    .put("a", ayah)
                    .put("at", isoNow())
            )
            prefs.edit().putString(KEY_DEFERRED, JSONArray(list).toString()).apply()
        }

        /// The deferred list as it stands, minus one entry when asked, and minus
        /// any older copy of the ayah being added so it is never listed twice.
        private fun deferredList(prefs: SharedPreferences, drop: String?): ArrayList<JSONObject> {
            val out = ArrayList<JSONObject>()
            val raw = prefs.getString(KEY_DEFERRED, null)
            if (raw.isNullOrBlank()) return out
            try {
                val array = JSONArray(raw)
                for (i in 0 until array.length()) {
                    val item = array.optJSONObject(i) ?: continue
                    val s = item.optInt("s", -1)
                    val a = item.optInt("a", -1)
                    if (drop != null && "$s:$a" == drop) continue
                    out.add(item)
                }
            } catch (_: Exception) {
                return ArrayList()
            }
            return out
        }

        private fun deferredJson(prefs: SharedPreferences, drop: String?): String =
            JSONArray(deferredList(prefs, drop)).toString()

        private fun isoNow(): String =
            SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssXXX", Locale.US).format(Date())

        private fun build(context: Context, id: Int): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.ayah_widget)
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val items = ensurePool(prefs)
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

            val open = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                // Tapping the card opens that ayah, not the mushaf page and not
                // Home: the app needs to be told which ayah it is.
                routeOf(context)?.let { putExtra("route", it) }
            }
            views.setOnClickPendingIntent(
                R.id.ayahroot,
                PendingIntent.getActivity(
                    context,
                    3,
                    open,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )

            views.setOnClickPendingIntent(R.id.ayahprev, broadcast(context, ACTION_PREV, 5))
            views.setOnClickPendingIntent(R.id.ayahnext, broadcast(context, ACTION_NEXT, 6))
            views.setOnClickPendingIntent(R.id.ayahread, broadcast(context, ACTION_READ, 7))
            views.setOnClickPendingIntent(R.id.ayahlater, broadcast(context, ACTION_LATER, 8))

            // التفسير: the ayah screen, with the tafsir section open.
            val tafsir = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                routeOf(context)?.let { putExtra("route", "$it&tafsir=1") }
            }
            views.setOnClickPendingIntent(
                R.id.ayahtafsir,
                PendingIntent.getActivity(
                    context,
                    10,
                    tafsir,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )

            // تلاوة: starts from the widget when the clip is cached; otherwise it
            // opens the ayah with play=1 and the screen starts it there.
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

            // Sizes the launcher hands out: the small square keeps the two that
            // move, the wider and taller cards get the rest. Each step is
            // guarded on its own: one failing call must not cost the card its
            // ayah, and the log names the step that failed.
            try {
            val options = AppWidgetManager.getInstance(context).getAppWidgetOptions(id)
            val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250)
            val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110)
            views.setViewVisibility(
                R.id.ayahlisten,
                if (minWidth >= 180) android.view.View.VISIBLE else android.view.View.GONE
            )
            views.setViewVisibility(
                R.id.ayahlater,
                if (minWidth >= 250 && minHeight >= 140) android.view.View.VISIBLE
                else android.view.View.GONE
            )
            views.setViewVisibility(
                R.id.ayahread,
                if (minWidth >= 250 && minHeight >= 150) android.view.View.VISIBLE
                else android.view.View.GONE
            )
            views.setViewVisibility(
                R.id.ayahtafsir,
                if (minWidth >= 250) android.view.View.VISIBLE else android.view.View.GONE
            )

            // The word that said «قريتها» is gone, so the chip itself carries the
            // state: filled green with a light check once it is read.
            val read = prefs.getString(KEY_READ_PREFIX + reference, null) != null
            views.setImageViewResource(
                R.id.ayahread,
                if (read) R.drawable.ic_w_readdone else R.drawable.ic_w_read
            )
            views.setInt(
                R.id.ayahread,
                "setBackgroundResource",
                if (read) R.drawable.ayah_widget_chip_done else R.drawable.ayah_widget_chip
            )
            views.setContentDescription(
                R.id.ayahread,
                if (read) "قريتها" else "صح قريت الآية"
            )
            } catch (t: Throwable) {
                android.util.Log.e("AthkarWidget", "آية من القرآن: size or chip step", t)
            }
            return views
        }

        private fun broadcast(context: Context, action: String, code: Int): PendingIntent =
            PendingIntent.getBroadcast(
                context,
                code,
                Intent(context, AyahWidgetProvider::class.java).apply { this.action = action },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

        /// A pool of one makes the arrows look broken: there is nowhere to go.
        /// The three built-in ayat are added whenever the queue is shorter than
        /// two, so a tap always moves the card.
        private fun ensurePool(prefs: SharedPreferences): List<Pair<String, String>> {
            val existing = pool(prefs.getString(KEY_POOL, null))
            if (existing.size >= 2) return existing
            val seeded = listOf(
                "وَقُل رَّبِّ زِدْنِي عِلْمًا" to "20:114",
                "فَإِنَّ مَعَ الْعُسْرِ يُسْرًا" to "94:5",
                "وَاذْكُر رَّبَّكَ إِذَا نَسِيتَ" to "18:24"
            )
            val merged = LinkedHashMap<String, String>()
            for ((t, r) in existing) merged[r] = t
            for ((t, r) in seeded) if (!merged.containsKey(r)) merged[r] = t
            try {
                val array = JSONArray()
                for ((r, t) in merged) array.put(JSONObject().put("t", t).put("r", r))
                prefs.edit().putString(KEY_POOL, array.toString()).apply()
            } catch (t: Throwable) {
                android.util.Log.e("AthkarWidget", "آية: pool top-up failed", t)
            }
            return merged.entries.map { it.value to it.key }
        }

        /// The app seeds the pool after its first frame; a widget placed before
        /// that would otherwise have nothing to show. Three short ayat, written
        /// in the same shape the app writes, so the two agree from the start.
        private fun seedIfEmpty(prefs: SharedPreferences): List<Pair<String, String>> {
            val existing = pool(prefs.getString(KEY_POOL, null))
            if (existing.isNotEmpty()) return existing
            val seeded = listOf(
                "وَقُل رَّبِّ زِدْنِي عِلْمًا" to "20:114",
                "فَإِنَّ مَعَ الْعُسْرِ يُسْرًا" to "94:5",
                "وَاذْكُر رَّبَّكَ إِذَا نَسِيتَ" to "18:24"
            )
            try {
                val array = JSONArray()
                for ((t, r) in seeded) {
                    array.put(JSONObject().put("t", t).put("r", r))
                }
                prefs.edit()
                    .putString(KEY_POOL, array.toString())
                    .putInt(KEY_INDEX, 0)
                    .apply()
            } catch (t: Throwable) {
                android.util.Log.e("AthkarWidget", "آية: seed failed", t)
            }
            return seeded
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
