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
import android.widget.RemoteViews
import java.util.Calendar
import java.text.SimpleDateFormat
import java.util.Locale
import kotlin.math.min

/**
 * The dhikr counter, outside the app: the same dhikr, the same count, the same
 * ring with the break in it. It reads and writes the store the Flutter screen
 * uses, so tapping here counts for the screen and tapping there counts for this.
 */
class DhikrWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        when (intent.action) {
            ACTION_COUNT -> {
                rolloverIfNewDay(prefs)
                val target = prefs.getInt(KEY_TARGET, 0)
                val count = prefs.getInt(KEY_COUNT, 0)
                if (target <= 0 || count >= target) return
                prefs.edit().putInt(KEY_COUNT, count + 1).apply()
                refreshAll(context)
            }
            ACTION_RESET -> {
                prefs.edit().putInt(KEY_COUNT, 0).apply()
                refreshAll(context)
            }
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, build(context, id))
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle
    ) {
        manager.updateAppWidget(id, build(context, id))
    }

    companion object {
        private const val PREFS = "FlutterSharedPreferences"
        private const val KEY_COUNT = "flutter.dhikr_count"
        private const val KEY_TARGET = "flutter.dhikr_target"
        private const val KEY_TEXT = "flutter.dhikr_text"
        private const val KEY_DAY = "flutter.dhikr_day"

        const val ACTION_COUNT = "com.example.quran_adhkar_app.DHIKR_COUNT"
        const val ACTION_RESET = "com.example.quran_adhkar_app.DHIKR_RESET"

        /** Called from the activity so the card matches the screen at once. */
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, DhikrWidgetProvider::class.java)
            )
            for (id in ids) manager.updateAppWidget(id, build(context, id))
        }

        private fun rolloverIfNewDay(prefs: android.content.SharedPreferences) {
            val today = SimpleDateFormat("yyyy-MM-dd", Locale.US)
                .format(Calendar.getInstance().time)
            if (prefs.getString(KEY_DAY, null) != today) {
                prefs.edit().putInt(KEY_COUNT, 0).putString(KEY_DAY, today).apply()
            }
        }

        private fun arabic(n: Int): String {
            val digits = charArrayOf('٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩')
            return n.toString().map { digits[it - '0'] }.joinToString("")
        }

        /** The ring, drawn here so it carries the same break as the screen's. */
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
            // Same geometry as the screen's GapRing: one break, ahead of the fill.
            val sweep = if (progress > 0f) maxOf(360f * progress, 10f) else 0f
            val gap = 26f

            if (progress > 0f) {
                paint.color = 0xFFC5A46D.toInt()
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

        private fun pending(context: Context, action: String): PendingIntent =
            PendingIntent.getBroadcast(
                context,
                action.hashCode(),
                Intent(context, DhikrWidgetProvider::class.java).setAction(action),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

        private fun build(context: Context, id: Int): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.dhikr_widget)
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            rolloverIfNewDay(prefs)

            val count = prefs.getInt(KEY_COUNT, 0)
            val target = prefs.getInt(KEY_TARGET, 0)
            val text = prefs.getString(KEY_TEXT, null)

            views.setTextViewText(
                R.id.dhikrText,
                text ?: "افتح التطبيق واختار ذكرًا"
            )
            views.setTextViewText(R.id.dhikrCount, arabic(count))
            views.setTextViewText(
                R.id.dhikrOf,
                if (target > 0) "من ${arabic(target)}" else ""
            )

            // The card is resized by the launcher; the ring has to fit whatever
            // height is left after the text row, and the reset label has no room
            // in the small square.
            val options = AppWidgetManager.getInstance(context).getAppWidgetOptions(id)
            val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 190)
            val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 180)
            val compact = minWidth < 180 || minHeight < 180
            views.setViewVisibility(
                R.id.dhikrReset,
                if (compact) android.view.View.GONE else android.view.View.VISIBLE
            )
            views.setTextViewTextSize(
                R.id.dhikrOf,
                android.util.TypedValue.COMPLEX_UNIT_SP,
                if (compact) 9f else 11f
            )
            val ringDp = if (compact) 80 else 112
            val density = context.resources.displayMetrics.density
            val sizePx = (ringDp * density).toInt()
            views.setImageViewBitmap(R.id.dhikrRing, ring(count, target, sizePx, 9 * density))

            views.setOnClickPendingIntent(R.id.dhikrTap, pending(context, ACTION_COUNT))
            views.setOnClickPendingIntent(R.id.dhikrReset, pending(context, ACTION_RESET))
            return views
        }
    }
}
