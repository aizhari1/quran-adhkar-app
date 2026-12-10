package com.example.quran_adhkar_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONArray

class AdhkarWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = draw(c, m, ids)

    override fun onReceive(c: Context, intent: Intent) {
        super.onReceive(c, intent)
        if (intent.action != NEXT && intent.action != REFRESH) return
        if (intent.action == NEXT) {
            val s = c.getSharedPreferences("adhkar_widget", Context.MODE_PRIVATE)
            s.edit().putInt("i", s.getInt("i", 0) + 1).apply()
        }
        val m = AppWidgetManager.getInstance(c)
        draw(c, m, m.getAppWidgetIds(ComponentName(c, AdhkarWidget::class.java)))
    }

    private fun draw(c: Context, m: AppWidgetManager, ids: IntArray) {
        if (ids.isEmpty()) return
        val p = c.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val times = (p.getString("flutter.widget_times", "") ?: "")
            .split(",").mapNotNull { it.toLongOrNull() }
        val now = System.currentTimeMillis()
        // times alternate fajr, asr: an even index last passed means morning
        val last = times.indexOfLast { it <= now }
        val morning = last >= 0 && last % 2 == 0
        val list = JSONArray(
            p.getString(if (morning) "flutter.widget_morning" else "flutter.widget_evening", "[]"))
        val i = c.getSharedPreferences("adhkar_widget", Context.MODE_PRIVATE).getInt("i", 0)

        val v = RemoteViews(c.packageName, R.layout.adhkar_widget)
        v.setTextViewText(R.id.title, if (morning) "أذكار الصباح" else "أذكار المساء")
        v.setTextViewText(R.id.body,
            if (list.length() > 0) list.getString(i % list.length()) else "افتح التطبيق مرة")
        v.setOnClickPendingIntent(R.id.body, pending(c, NEXT))
        val open = c.packageManager.getLaunchIntentForPackage(c.packageName)
        v.setOnClickPendingIntent(R.id.title,
            PendingIntent.getActivity(c, 0, open, PendingIntent.FLAG_IMMUTABLE))
        ids.forEach { m.updateAppWidget(it, v) }

        times.firstOrNull { it > now }?.let {
            (c.getSystemService(Context.ALARM_SERVICE) as AlarmManager)
                .set(AlarmManager.RTC, it + 1000, pending(c, REFRESH))
        }
    }

    private fun pending(c: Context, action: String) = PendingIntent.getBroadcast(
        c, 0, Intent(c, AdhkarWidget::class.java).setAction(action),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

    companion object {
        const val NEXT = "adhkar.NEXT"
        const val REFRESH = "adhkar.REFRESH"
    }
}
