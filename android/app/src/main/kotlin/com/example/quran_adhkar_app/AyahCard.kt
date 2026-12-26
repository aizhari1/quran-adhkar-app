package com.example.quran_adhkar_app

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.widget.LinearLayout
import android.widget.TextView

/** One ayah as the unlock card shows it. */
data class AyahCardItem(
    val text: String,
    val reference: String,
    val surahName: String,
    val ayahNumber: Int,
    val tafsir: String,
)

/**
 * The ayah card: our own ground, our own band and medallion, our own type.
 *
 * Drawn with plain views because the card lives in an overlay window, outside
 * Flutter. Everything on it comes from the app's own data: the ayah text, the
 * tafsir (al-Muyassar, bundled) and the letter count, which is counted from the
 * text itself rather than stored.
 */
object AyahCard {

    private const val CREAM = "#FBF9F1"
    private const val INK = "#1B1B16"
    private const val GREEN = "#415A36"
    private const val GOLD = "#C5A46D"
    private const val TAFSIR_GREEN = "#2F5D3A"

    fun build(
        context: Context,
        item: AyahCardItem,
        position: Pair<Int, Int>?,
        onPrev: () -> Unit,
        onNext: () -> Unit,
        onShare: () -> Unit,
        onOpen: () -> Unit,
    ): View {
        val density = context.resources.displayMetrics.density
        fun dp(value: Int) = (value * density).toInt()

        val root = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(22).toFloat()
                setColor(Color.parseColor(CREAM))
                setStroke(dp(1), Color.parseColor(GOLD))
            }
        }

        root.addView(BandView(context), LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, dp(58)))

        root.addView(TextView(context).apply {
            text = item.text
            setTextColor(Color.parseColor(INK))
            typeface = quranTypeface(context)
            textSize = 23f
            gravity = Gravity.CENTER
            setLineSpacing(dp(10).toFloat(), 1f)
            setPadding(dp(18), dp(14), dp(18), dp(6))
        })

        val ref = if (item.surahName.isBlank()) item.reference
        else "${item.surahName} · ${item.ayahNumber}"
        root.addView(TextView(context).apply {
            text = ref
            setTextColor(Color.parseColor(GOLD))
            typeface = Typeface.create("serif", Typeface.NORMAL)
            textSize = 12.5f
            gravity = Gravity.CENTER
            setPadding(dp(18), 0, dp(18), dp(4))
        })

        root.addView(LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            setPadding(dp(18), 0, dp(18), dp(6))
            addView(iconButton(context, "‹", onPrev))
            addView(iconButton(context, "شارك", onShare))
            addView(iconButton(context, "›", onNext))
        })

        val letters = countLetters(item.text)
        root.addView(TextView(context).apply {
            text = "عدد الحروف في هذه الآية: $letters"
            setTextColor(Color.parseColor(TAFSIR_GREEN))
            typeface = Typeface.create("serif", Typeface.NORMAL)
            textSize = 11.5f
            gravity = Gravity.CENTER
            setPadding(dp(18), 0, dp(18), dp(8))
        })

        if (item.tafsir.isNotBlank()) {
            root.addView(TextView(context).apply {
                text = item.tafsir
                setTextColor(Color.parseColor(TAFSIR_GREEN))
                typeface = Typeface.create("serif", Typeface.NORMAL)
                textSize = 14f
                gravity = Gravity.START or Gravity.RIGHT
                setLineSpacing(dp(6).toFloat(), 1.1f)
                setPadding(dp(18), 0, dp(18), dp(12))
                maxLines = 9
            })
        }

        if (position != null && position.second > 1) {
            root.addView(dots(context, position.first, minOf(position.second, 8)))
        }

        root.addView(TextView(context).apply {
            text = "اقرأها كاملة"
            setTextColor(Color.parseColor(GREEN))
            typeface = Typeface.create("serif", Typeface.BOLD)
            textSize = 12f
            gravity = Gravity.CENTER
            setPadding(dp(18), dp(4), dp(18), dp(14))
            setOnClickListener { onOpen() }
        })

        return root
    }

    private fun iconButton(context: Context, label: String, action: () -> Unit): TextView =
        TextView(context).apply {
            text = label
            setTextColor(Color.parseColor(GOLD))
            textSize = if (label.length == 1) 20f else 12f
            gravity = Gravity.CENTER
            setPadding(
                (14 * context.resources.displayMetrics.density).toInt(),
                (4 * context.resources.displayMetrics.density).toInt(),
                (14 * context.resources.displayMetrics.density).toInt(),
                (4 * context.resources.displayMetrics.density).toInt())
            setOnClickListener { action() }
        }

    private fun dots(context: Context, current: Int, total: Int): View {
        val density = context.resources.displayMetrics.density
        fun dp(value: Int) = (value * density).toInt()
        return LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(4))
            for (i in 0 until total) {
                addView(View(context).apply {
                    background = GradientDrawable().apply {
                        shape = GradientDrawable.OVAL
                        setColor(Color.parseColor(if (i == current % total) GREEN else "#D8D2C0"))
                    }
                }, LinearLayout.LayoutParams(dp(6), dp(6)).also {
                    it.setMargins(dp(3), 0, dp(3), 0)
                })
            }
        }
    }

    /** The ayah in the app's own mushaf face, from the fonts the app ships. */
    private fun quranTypeface(context: Context): Typeface = try {
        Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/Amiri-Regular.ttf")
    } catch (_: Throwable) {
        Typeface.create("serif", Typeface.NORMAL)
    }

    /**
     * The letters of the ayah, counted from its own text: the marks, the spaces
     * and the tatweel are not letters, so they are not counted.
     */
    fun countLetters(text: String): Int {
        var count = 0
        for (ch in text) {
            val code = ch.code
            val letter = (code in 0x0621..0x064A) || (code in 0x066E..0x06D3) ||
                (code in 0x06FA..0x06FF)
            if (letter) count++
        }
        return count
    }

    /** The band across the top of the card, with the medallion at its centre. */
    private class BandView(context: Context) : View(context) {
        private val band = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor(GREEN)
        }
        private val line = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor(GOLD)
            style = Paint.Style.STROKE
            strokeWidth = 1.5f * resources.displayMetrics.density
        }
        private val medallion = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor(CREAM)
        }

        override fun onDraw(canvas: Canvas) {
            super.onDraw(canvas)
            val w = width.toFloat()
            val h = height.toFloat()
            canvas.drawRect(0f, 0f, w, h, band)
            canvas.drawLine(0f, h - 1f, w, h - 1f, line)
            val cx = w / 2f
            val cy = h / 2f
            val r = h * 0.42f
            canvas.drawCircle(cx, cy, r, medallion)
            canvas.drawCircle(cx, cy, r, line)
            canvas.drawCircle(cx, cy, r * 0.55f, line)
        }
    }
}
