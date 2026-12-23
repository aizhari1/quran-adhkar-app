package com.example.quran_adhkar_app

import android.appwidget.AppWidgetManager
import android.content.Context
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
        build: (Int) -> RemoteViews,
    ) {
        for (id in ids) {
            val views = try {
                build(id)
            } catch (t: Throwable) {
                Log.e(TAG, "$name: could not be built", t)
                fallback(context, name)
            }
            try {
                manager.updateAppWidget(id, views)
            } catch (t: Throwable) {
                Log.e(TAG, "$name: could not be applied", t)
            }
        }
    }

    private fun fallback(context: Context, name: String): RemoteViews =
        RemoteViews(context.packageName, R.layout.widget_loading_error).apply {
            setTextViewText(R.id.widget_error_text, name)
        }
}
