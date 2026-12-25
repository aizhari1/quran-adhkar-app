package com.example.quran_adhkar_app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory

/// The two icons every notification the app posts carries.
///
/// The small icon is the wordmark silhouette in `R.drawable.ic_stat`, drawn at
/// each density with the strokes thickened enough to survive 24dp: Android
/// masks it to one colour in the status bar, and a coloured icon there turns
/// into a white square. The large icon is the app's own icon, decoded once and
/// kept, which is what the shade and the adhan alert actually show.
object Notifications {
    private var cached: Bitmap? = null

    fun largeIcon(context: Context): Bitmap? {
        cached?.let { return it }
        val bitmap = try {
            BitmapFactory.decodeResource(context.resources, R.mipmap.ic_launcher)
        } catch (_: Throwable) {
            null
        }
        cached = bitmap
        return bitmap
    }
}
