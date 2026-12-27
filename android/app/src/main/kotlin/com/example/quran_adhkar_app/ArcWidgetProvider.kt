package com.example.quran_adhkar_app

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.widget.RemoteViews
import java.util.Calendar

/**
 * The week on an arc with today at its crown, the two dates either side of a
 * crescent, and the six times of the day in cells with the coming one in gold.
 *
 * The whole card is one bitmap, so the arc and the Amiri face come out the same
 * on every launcher; fitCenter keeps its shape when the card is resized.
 */
class ArcWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        WidgetSafety.update(context, manager, ids, "قوس الأسبوع") { render(context) }
    }

    companion object {
        private const val W = 1000
        private const val H = 520
        private const val CREAM = 0xFFF8FAF0.toInt()
        private const val GOLD = 0xFFE7C87E.toInt()
        private const val INK = 0xFF22351F.toInt()
        private val days = listOf(
            "الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"
        )

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, ArcWidgetProvider::class.java))
            WidgetSafety.update(context, manager, ids, "قوس الأسبوع") { render(context) }
        }

        private fun render(context: Context): RemoteViews =
            RemoteViews(context.packageName, R.layout.arc_widget).apply {
                setImageViewBitmap(R.id.arc_widget_image, draw(context))
                setOnClickPendingIntent(R.id.arc_widget_root, PrayerSchedule.openPrayer(context))
            }

        private fun draw(context: Context): Bitmap {
            val out = Bitmap.createBitmap(W, H, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(out)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG)
            val face = try {
                Typeface.createFromAsset(context.assets, "fonts/Amiri-Bold.ttf")
            } catch (_: Throwable) {
                Typeface.SERIF
            }
            paint.typeface = face

            fun text(value: String, x: Float, y: Float, size: Float, color: Int,
                     align: Paint.Align = Paint.Align.CENTER) {
                paint.style = Paint.Style.FILL
                paint.textSize = size
                paint.color = color
                paint.textAlign = align
                // Right-to-left mark: a date that opens with digits keeps its order.
                canvas.drawText("\u200F$value", x, y, paint)
            }

            paint.shader = LinearGradient(0f, 0f, 0f, H.toFloat(), INK, 0xFF152312.toInt(),
                Shader.TileMode.CLAMP)
            canvas.drawRoundRect(RectF(0f, 0f, W.toFloat(), H.toFloat()), 48f, 48f, paint)
            paint.shader = null

            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 3f
            paint.color = 0x99E7C87E.toInt()
            canvas.drawPath(Path().apply {
                moveTo(40f, 190f)
                quadTo(500f, 40f, 960f, 190f)
            }, paint)

            // Yesterday sits to the right, tomorrow to the left.
            val today = Calendar.getInstance().get(Calendar.DAY_OF_WEEK) - 1
            for (offset in -2..2) {
                val x = 500f - offset * 200f
                val t = (x - 40f) / 920f
                val y = 190f - 300f * t * (1 - t)
                val far = kotlin.math.abs(offset)
                text(days[(today + offset + 7) % 7], x, y - 24f,
                    if (far == 0) 70f else 46f - far * 3f,
                    if (far == 0) GOLD else if (far == 1) 0xCCF8FAF0.toInt() else 0x80F8FAF0.toInt())
            }
            paint.style = Paint.Style.FILL
            paint.color = GOLD
            canvas.drawCircle(500f, 115f, 9f, paint)

            val date = HijriDate.today(context)
            val crescent = Path().apply { addCircle(500f, 188f, 24f, Path.Direction.CW) }
            crescent.op(Path().apply { addCircle(513f, 179f, 22f, Path.Direction.CW) },
                Path.Op.DIFFERENCE)
            paint.color = GOLD
            canvas.drawPath(crescent, paint)
            text(date.gregorian, 700f, 232f, 36f, CREAM)
            text(date.hijri.removeSuffix(" ه") + " هـ", 300f, 232f, 36f, CREAM)

            val all = PrayerSchedule.read(context)
            val now = System.currentTimeMillis()
            val day = PrayerSchedule.dayKey(now)
            val todays = all.filter { PrayerSchedule.dayKey(it.at) == day }.associateBy { it.key }
            val next = all.firstOrNull { it.at > now }
            PrayerSchedule.cardLabels.entries.forEachIndexed { i, (key, label) ->
                val right = 960f - (i % 3) * 312f
                val top = 260f + (i / 3) * 118f
                val isNext = next != null && next.key == key
                // After isha the gold cell is tomorrow's fajr, with its own time.
                val shown = if (isNext) next else todays[key]
                paint.style = Paint.Style.FILL
                paint.color = if (isNext) GOLD else 0x17F8FAF0
                canvas.drawRoundRect(RectF(right - 296f, top, right, top + 104f), 30f, 30f, paint)
                val ink = if (isNext) INK else CREAM
                text(label, right - 22f, top + 66f, 38f, ink, Paint.Align.RIGHT)
                text(shown?.let { PrayerSchedule.timeLabel(it.at) } ?: "–",
                    right - 274f, top + 66f, 38f, ink, Paint.Align.LEFT)
            }
            return out
        }
    }
}
