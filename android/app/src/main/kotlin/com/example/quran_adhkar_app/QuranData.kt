package com.example.quran_adhkar_app

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/** The bundled mushaf and Muyassar tafsir, read from the app's own assets. */
internal object QuranData {
    data class Ayah(val surah: Int, val number: Int, val text: String, val juz: Int) {
        val key get() = "$surah:$number"
        val surahName get() = NAMES[surah - 1]
    }

    private var ayat: List<Ayah>? = null
    private var tafsir: JSONObject? = null

    private fun asset(context: Context, path: String) =
        context.assets.open("flutter_assets/$path").bufferedReader().use { it.readText() }

    /** Call off the main thread the first time. */
    @Synchronized
    fun load(context: Context): List<Ayah> {
        ayat?.let { return it }
        val pages = JSONArray(asset(context, "assets/quran/quran.json"))
        val out = ArrayList<Ayah>(6236)
        for (p in 0 until pages.length()) {
            val page = pages.getJSONArray(p)
            for (i in 0 until page.length()) {
                val row = page.getJSONArray(i)
                out.add(Ayah(row.getInt(0), row.getInt(1), joinBrokenWords(row.getString(2)), row.getInt(3)))
            }
        }
        tafsir = JSONObject(asset(context, "assets/tafsir/muyassar.json"))
        ayat = out
        return out
    }

    /// The dataset splits an open fathatan from the alef after it; join them,
    /// as lib/features/quran/data/quran_text.dart does for the app's screens.
    private val BROKEN = Regex("\u08F0 (?=[\u0627\u0649][\u0610-\u061A\u06D6-\u06ED]*(?: |\u200F|$))")

    private fun joinBrokenWords(text: String) = text.replace(BROKEN, "\u08F0")

    fun tafsirOf(ayah: Ayah): String = tafsir?.optString(ayah.key).orEmpty()

    private val NAMES = arrayOf(
        "الفاتحة", "البقرة", "آل عمران", "النساء", "المائدة", "الأنعام",
        "الأعراف", "الأنفال", "التوبة", "يونس", "هود", "يوسف",
        "الرعد", "ابراهيم", "الحجر", "النحل", "الإسراء", "الكهف",
        "مريم", "طه", "الأنبياء", "الحج", "المؤمنون", "النور",
        "الفرقان", "الشعراء", "النمل", "القصص", "العنكبوت", "الروم",
        "لقمان", "السجدة", "الأحزاب", "سبإ", "فاطر", "يس",
        "الصافات", "ص", "الزمر", "غافر", "فصلت", "الشورى",
        "الزخرف", "الدخان", "الجاثية", "الأحقاف", "محمد", "الفتح",
        "الحجرات", "ق", "الذاريات", "الطور", "النجم", "القمر",
        "الرحمن", "الواقعة", "الحديد", "المجادلة", "الحشر", "الممتحنة",
        "الصف", "الجمعة", "المنافقون", "التغابن", "الطلاق", "التحريم",
        "الملك", "القلم", "الحاقة", "المعارج", "نوح", "الجن",
        "المزمل", "المدثر", "القيامة", "الانسان", "المرسلات", "النبإ",
        "النازعات", "عبس", "التكوير", "الإنفطار", "المطففين", "الإنشقاق",
        "البروج", "الطارق", "الأعلى", "الغاشية", "الفجر", "البلد",
        "الشمس", "الليل", "الضحى", "الشرح", "التين", "العلق",
        "القدر", "البينة", "الزلزلة", "العاديات", "القارعة", "التكاثر",
        "العصر", "الهمزة", "الفيل", "قريش", "الماعون", "الكوثر",
        "الكافرون", "النصر", "المسد", "الإخلاص", "الفلق", "الناس",
    )
}
