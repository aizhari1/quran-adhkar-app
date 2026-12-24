package com.example.quran_adhkar_app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.util.Log
import kotlin.math.ceil

/**
 * Display text for the widgets, drawn here rather than set as a string.
 *
 * RemoteViews cannot use a bundled font in a layout — a font resource in a
 * RemoteViews layout fails in the launcher's inflater — so the text that has
 * to carry the display face is drawn to a bitmap with the real typeface and
 * handed to the card as an image. Body text stays on system fonts.
 *
 * The face is Amiri Bold (SIL Open Font License 1.1), bundled at
 * assets/fonts/Amiri-Bold.ttf: a Naskh display face that reads as the
 * reference's heavy Arabic without borrowing its font.
 */
object WidgetText {
    private const val TAG = "AthkarWidget"
    private const val PATH = "fonts/Amiri-Bold.ttf"

    private var face: Typeface? = null

    private fun typeface(context: Context): Typeface? {
        face?.let { return it }
        return try {
            Typeface.createFromAsset(context.assets, PATH).also { face = it }
        } catch (t: Throwable) {
            Log.e(TAG, "display face missing, falling back to the system serif", t)
            Typeface.SERIF
        }
    }

    /**
     * One line of display text. [sizePx] is the type size in pixels; the bitmap
     * is sized to the text, capped at [maxWidthPx] so a long line cannot blow up
     * the card's memory.
     */
    fun bitmap(
        context: Context,
        text: String,
        sizePx: Float,
        // Long, because every caller passes an ARGB literal and Kotlin types a
        // literal above Int.MAX_VALUE as Long: the widget code did not compile
        // until this took the type the callers actually write.
        color: Long,
        maxWidthPx: Int = 900,
    ): Bitmap {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = typeface(context)
            textSize = sizePx
            this.color = color.toInt()
        }
        val metrics = paint.fontMetrics
        val measured = ceil(paint.measureText(text)).toInt().coerceAtLeast(1)
        val width = measured.coerceAtMost(maxWidthPx)
        val height = ceil(metrics.descent - metrics.ascent).toInt().coerceAtLeast(1)
        val out = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        canvas.drawText(text, 0f, -metrics.ascent, paint)
        return out
    }
}
