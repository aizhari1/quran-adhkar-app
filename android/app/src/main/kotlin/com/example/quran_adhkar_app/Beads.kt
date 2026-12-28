package com.example.quran_adhkar_app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/**
 * The sebha as the widgets draw it: a ring of beads that light one by one, the
 * count in the middle. A round is 33 beads, or the goal itself when smaller.
 */
object Beads {
    fun draw(context: Context, count: Int, target: Int, sizePx: Int): Bitmap {
        val size = sizePx.coerceIn(120, 600)
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val round = if (target in 1..33) target else 33
        val lit = if (count <= 0) 0 else (count - 1) % round + 1
        val done = target > 0 && count >= target

        val centre = size / 2f
        val path = size * 0.43f
        // The top is left open for the leading bead.
        val gap = 2 * PI / (round + 2)
        val bead = minOf(size * 0.05f, (path * gap * 0.46f).toFloat())

        val thread = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = size * 0.006f
            color = 0x66E7C77E
        }
        canvas.drawCircle(centre, centre, path, thread)

        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        for (i in 0 until round) {
            val angle = -PI / 2 + gap * (i + 1.5)
            val x = centre + (path * cos(angle)).toFloat()
            val y = centre + (path * sin(angle)).toFloat()
            val on = done || i < lit
            paint.shader = RadialGradient(
                x - bead * 0.35f, y - bead * 0.35f, bead * 1.5f,
                if (on) 0xFFFFF0C2.toInt() else 0xFF4F7A63.toInt(),
                if (on) 0xFFB98F45.toInt() else 0xFF234736.toInt(),
                Shader.TileMode.CLAMP
            )
            canvas.drawCircle(x, y, bead, paint)
        }
        paint.shader = null
        paint.color = 0xFFE7C77E.toInt()
        val head = size * 0.028f
        canvas.drawRoundRect(
            RectF(centre - head, centre - path - head * 2.2f,
                centre + head, centre - path + head * 2.2f),
            head, head, paint
        )

        val face = try {
            Typeface.createFromAsset(context.assets, "fonts/Amiri-Bold.ttf")
        } catch (_: Throwable) {
            Typeface.DEFAULT_BOLD
        }
        val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = face
            textAlign = Paint.Align.CENTER
            color = 0xFFFBF8EE.toInt()
            textSize = size * if (count >= 1000) 0.22f else 0.30f
        }
        canvas.drawText(HijriDate.arabic(count), centre, centre + size * 0.07f, text)
        text.textSize = size * 0.085f
        text.color = 0xFFE7C77E.toInt()
        val under = when {
            done -> "تم الهدف ✓"
            target > 0 -> "من ${HijriDate.arabic(target)}"
            else -> ""
        }
        canvas.drawText(under, centre, centre + size * 0.23f, text)
        return bitmap
    }
}
