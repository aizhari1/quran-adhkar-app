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
import android.widget.RemoteViews
import kotlin.math.min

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
                val target = prefs.getInt(DhikrWidgetProvider.KEY_TARGET, 0)
                val count = prefs.getInt(DhikrWidgetProvider.KEY_COUNT, 0)
                if (target <= 0 || count >= target) return
                prefs.edit().putInt(DhikrWidgetProvider.KEY_COUNT, count + 1).apply()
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

        /** The day's goal as a ring: gold on a faint track, one break in it. */
        private fun ring(count: Int, target: Int, sizePx: Int, strokePx: Float): Bitmap {
            val bitmap = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            val inset = strokePx / 2f + 1f
            val rect = RectF(inset, inset, sizePx - inset, sizePx - inset)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeWidth = strokePx
                strokeCap = Paint.Cap.ROUND
            }
            val progress = if (target <= 0) 0f else min(1f, count.toFloat() / target)
            val sweep = if (progress > 0f) maxOf(360f * progress, 10f) else 0f
            val gap = 26f
            if (progress > 0f) {
                paint.color = 0xFFE7C77E.toInt()
                canvas.drawArc(rect, -90f, sweep, false, paint)
            }
            val trackStart = -90f + sweep + if (progress > 0f) gap else 0f
            val trackSweep = 360f - sweep - (if (progress > 0f) gap else 0f)
            if (trackSweep > 1f) {
                paint.color = 0x55C5A46D.toInt()
                canvas.drawArc(rect, trackStart, trackSweep, false, paint)
            }
            return bitmap
        }

        private fun render(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.dhikr_ring_widget)
            views.setFloat(R.id.ring_bg, "setAlpha", 0.86f)
            val prefs = context.getSharedPreferences(DhikrWidgetProvider.PREFS, Context.MODE_PRIVATE)
            DhikrWidgetProvider.rolloverIfNewDay(prefs)

            val count = prefs.getInt(DhikrWidgetProvider.KEY_COUNT, 0)
            val target = prefs.getInt(DhikrWidgetProvider.KEY_TARGET, 0)
            val text = prefs.getString(DhikrWidgetProvider.KEY_TEXT, null)
            val percent = if (target <= 0) 0 else min(100, count * 100 / target)

            views.setTextViewText(R.id.ringText, text ?: "أَسْتَغْفِرُ اللَّهَ")
            views.setTextViewText(R.id.ringCount, count.toString())
            views.setTextViewText(
                R.id.ringOf,
                if (target > 0) "من ${HijriDate.arabic(target)}" else ""
            )
            views.setTextViewText(
                R.id.ringPercent,
                if (target > 0) "$percent%" else "—"
            )
            val density = context.resources.displayMetrics.density
            views.setImageViewBitmap(
                R.id.ringRing,
                ring(count, target, (72 * density).toInt(), 6.5f * density)
            )
            views.setOnClickPendingIntent(
                R.id.ringButton,
                PendingIntent.getBroadcast(
                    context,
                    DhikrWidgetProvider.ACTION_COUNT.hashCode(),
                    Intent(context, DhikrRingWidgetProvider::class.java)
                        .setAction(DhikrWidgetProvider.ACTION_COUNT),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
            views.setOnClickPendingIntent(
                R.id.ringCountRow,
                PendingIntent.getBroadcast(
                    context,
                    DhikrWidgetProvider.ACTION_COUNT.hashCode() + 1,
                    Intent(context, DhikrRingWidgetProvider::class.java)
                        .setAction(DhikrWidgetProvider.ACTION_COUNT),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
            return views
        }

        /// The ring with nothing stored: the default dhikr, zero of a hundred.
        fun defaults(context: Context): RemoteViews =
            RemoteViews(context.packageName, R.layout.dhikr_ring_widget).apply {
                setTextViewText(R.id.ringText, "أستغفر الله")
                setTextViewText(R.id.ringCount, "0")
                setTextViewText(R.id.ringOf, "من 100")
                setTextViewText(R.id.ringPercent, "0%")
            }
    }
}
