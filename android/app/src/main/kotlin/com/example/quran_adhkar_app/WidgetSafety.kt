package com.example.quran_adhkar_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.util.Log
import android.widget.RemoteViews

/**
 * Every widget is built through here.
 *
 * A widget that throws while its views are being built shows the launcher's
 * own card, "problem loading widget", which says nothing about the cause. Here
 * the exception is logged under one tag so it can be read from logcat, and the
 * widget falls back to a plain card instead of the launcher's error.
 */
object WidgetSafety {
    private const val TAG = "AthkarWidget"

    fun update(
        context: Context,
        manager: AppWidgetManager,
        ids: IntArray,
        name: String,
        fallbackText: String? = null,
        fallbackReference: String? = null,
        build: (Int) -> RemoteViews,
    ) {
        for (id in ids) {
            val views = try {
                build(id)
            } catch (t: Throwable) {
                Log.e(TAG, "$name: could not be built", t)
                fallback(context, name, fallbackText, fallbackReference)
            }
            try {
                manager.updateAppWidget(id, views)
            } catch (t: Throwable) {
                Log.e(TAG, "$name: could not be applied", t)
            }
        }
    }

    private fun fallback(
        context: Context,
        name: String,
        text: String?,
        reference: String?,
    ): RemoteViews =
        RemoteViews(context.packageName, R.layout.widget_loading_error).apply {
            setTextViewText(R.id.widget_error_text, text ?: name)
            setTextViewText(
                R.id.widget_error_sub,
                if (text == null) "افتح التطبيق مرة واحدة لتحديث الودجت"
                else (reference ?: "")
            )
            // The card has to open the app as well: a widget that does nothing
            // when tapped reads as broken even when it is showing something.
            setOnClickPendingIntent(
                R.id.widget_error_root,
                PendingIntent.getActivity(
                    context,
                    99,
                    Intent(context, MainActivity::class.java).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP
                    },
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
        }
}
