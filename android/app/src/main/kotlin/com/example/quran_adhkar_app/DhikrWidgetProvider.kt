package com.example.quran_adhkar_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import kotlin.math.min

/**
 * The dhikr counter, outside the app: the same dhikr, the same count, the same
 * daily goal. It reads and writes the store the Flutter screen uses, so tapping
 * here counts for the screen and tapping there counts for this — and the tap
 * lands without the app being opened.
 *
 * Two shapes, one layout: a wide card shows the dhikr, the count against the
 * goal, a bar and the big tap target; a small square drops the header and the
 * bar and puts the count inside the ring instead.
 */
class DhikrWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        when (intent.action) {
            ACTION_COUNT -> {
                rolloverIfNewDay(prefs)
                // No target stored yet: the card shows «من 100», so that is the
                // target the counter counts against. Returning here made the
                // button a no-op on a fresh install.
                var target = prefs.getInt(KEY_TARGET, 0)
                if (target <= 0) {
                    target = 100
                    prefs.edit().putInt(KEY_TARGET, target).apply()
                }
                val count = prefs.getInt(KEY_COUNT, 0)
                if (count >= target) {
                    refreshAll(context)
                    return
                }
                prefs.edit().putInt(KEY_COUNT, count + 1).apply()
                android.util.Log.i("AthkarWidget", "ذكر: count ${count + 1} of $target")
                refreshAll(context)
            }
            ACTION_RESET -> {
                prefs.edit().putInt(KEY_COUNT, 0).apply()
                refreshAll(context)
            }
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        WidgetSafety.update(
                context, manager, ids, "ذكر — كارت",
                fallbackBuilder = { defaults(it) }
            ) { build(context, it) }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle
    ) {
        WidgetSafety.update(
            context, manager, intArrayOf(id), "ذكر — كارت",
            fallbackText = null, fallbackReference = null,
            fallbackBuilder = { defaults(it) }
        ) { build(context, id) }
    }

    companion object {
        const val PREFS = "FlutterSharedPreferences"
        const val KEY_COUNT = "flutter.dhikr_count"
        const val KEY_TARGET = "flutter.dhikr_target"
        const val KEY_TEXT = "flutter.dhikr_text"
        const val KEY_DAY = "flutter.dhikr_day"

        const val ACTION_COUNT = "com.example.quran_adhkar_app.DHIKR_COUNT"
        const val ACTION_RESET = "com.example.quran_adhkar_app.DHIKR_RESET"

        /** Called from the activity so the card matches the screen at once. */
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, DhikrWidgetProvider::class.java)
            )
            WidgetSafety.update(
                context, manager, ids, "ذكر — كارت",
                fallbackBuilder = { defaults(it) }
            ) { build(context, it) }
        }

        internal fun rolloverIfNewDay(prefs: android.content.SharedPreferences) {
            val today = SimpleDateFormat("yyyy-MM-dd", Locale.US)
                .format(Calendar.getInstance().time)
            if (prefs.getString(KEY_DAY, null) != today) {
                prefs.edit().putInt(KEY_COUNT, 0).putString(KEY_DAY, today).apply()
            }
        }

        private fun arabic(n: Int): String = HijriDate.arabic(n)

        /** The day's goal as a bar: gold on a faint gold track, round caps. */
        private fun bar(count: Int, target: Int, widthPx: Int, heightPx: Int): Bitmap {
            val w = maxOf(widthPx, 1)
            val h = maxOf(heightPx, 1)
            val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            val radius = h / 2f
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.FILL
                color = 0x40C5A46D
            }
            canvas.drawRoundRect(RectF(0f, 0f, w.toFloat(), h.toFloat()), radius, radius, paint)
            val progress = if (target <= 0) 0f else min(1f, count.toFloat() / target)
            if (progress > 0f) {
                val fill = maxOf(w * progress, h.toFloat())
                paint.color = 0xFFC5A46D.toInt()
                canvas.drawRoundRect(RectF(0f, 0f, fill, h.toFloat()), radius, radius, paint)
            }
            return bitmap
        }

        private fun pending(context: Context, action: String): PendingIntent =
            PendingIntent.getBroadcast(
                context,
                action.hashCode(),
                Intent(context, DhikrWidgetProvider::class.java).setAction(action),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

        private fun build(context: Context, id: Int): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.dhikr_widget)
            views.setFloat(R.id.dhikrBg, "setAlpha", 0.86f)
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            // A redraw must never zero the day's count. The rollover runs on a
            // tap, which is the moment the count is about to change anyway.

            val count = prefs.getInt(KEY_COUNT, 0)
            val target = prefs.getInt(KEY_TARGET, 0)
            val text = prefs.getString(KEY_TEXT, null)
            val percent = if (target <= 0) 0 else min(100, count * 100 / target)

            views.setImageViewBitmap(R.id.dhikrText,
                WidgetText.bitmap(context, text ?: "أَسْتَغْفِرُ اللَّهَ", 46f, 0xFFFBF8EE))
            views.setTextViewText(R.id.dhikrCount, count.toString())
            // The slash is its own view: inside one string the bidi run puts it
            // on the wrong side of the number.
            views.setTextViewText(R.id.dhikrOf, if (target > 0) "من ${target}" else "")
            views.setViewVisibility(R.id.dhikrSlash, if (target > 0) View.VISIBLE else View.GONE)
            views.setTextViewText(
                R.id.dhikrPercent,
                if (target > 0) "$percent% من هدفك اليومي" else "حدّد هدفك من التطبيق"
            )

            // The launcher decides how much room the card gets; the same layout
            // has to answer for a wide card and for the small square.
            val options = AppWidgetManager.getInstance(context).getAppWidgetOptions(id)
            val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 190)
            val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250)
            val compact = minWidth < 250 || minHeight < 150

            val density = context.resources.displayMetrics.density
            views.setImageViewResource(
                R.id.dhikrBg,
                if (compact) R.drawable.w_bg_dhikr_small else R.drawable.w_bg_dhikr_card
            )
            views.setViewVisibility(R.id.dhikrHeader, if (compact) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.dhikrBar, if (compact) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.dhikrPercent, if (compact) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.dhikrCountRow, View.VISIBLE)
            views.setViewVisibility(R.id.dhikrReset, if (compact) View.GONE else View.VISIBLE)

            val widthPx = ((minWidth - 28) * density).toInt()
            val heightPx = (7 * density).toInt()
            views.setImageViewBitmap(R.id.dhikrBar, bar(count, target, widthPx, heightPx))

            val tap = pending(context, ACTION_COUNT)
            views.setOnClickPendingIntent(R.id.dhikrButton, tap)
            views.setOnClickPendingIntent(R.id.dhikrCountRow, tap)
            views.setOnClickPendingIntent(R.id.dhikrReset, pending(context, ACTION_RESET))
            return views
        }

        /// The card with nothing stored: the default dhikr and its target,
        /// written from constants so a fresh install shows a real card.
        fun defaults(context: Context): RemoteViews =
            RemoteViews(context.packageName, R.layout.dhikr_widget).apply {
                setImageViewBitmap(R.id.dhikrText,
                    WidgetText.bitmap(context, "أستغفر الله", 46f, 0xFFFBF8EE))
                setFloat(R.id.dhikrBg, "setAlpha", 0.86f)
                setTextViewText(R.id.dhikrCount, "0")
                setTextViewText(R.id.dhikrOf, "من 100")
                setTextViewText(R.id.dhikrPercent, "0%")
                setOnClickPendingIntent(
                    R.id.dhikrRoot,
                    PendingIntent.getActivity(
                        context, 301,
                        Intent(context, MainActivity::class.java).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                                Intent.FLAG_ACTIVITY_CLEAR_TOP
                            putExtra("route", "/dhikr")
                        },
                        PendingIntent.FLAG_UPDATE_CURRENT or
                            PendingIntent.FLAG_IMMUTABLE
                    )
                )
            }
    }
}
