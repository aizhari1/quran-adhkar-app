package com.example.quran_adhkar_app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar

/// «هل صليت …؟ سجّل صلاتك» — the one follow-up after a prayer.
///
/// It is posted a while after the adhan, and only when that prayer is still
/// unrecorded: the app's own record (`prayed_<day>`, the same key the home card
/// writes) is read here, so a prayer marked on any screen silences it. It has
/// its own switch and its own channel, so it can be turned off without touching
/// the adhan.
object PrayerLogNudge {
    const val ACTION = "com.example.quran_adhkar_app.PRAYER_LOG_NUDGE"
    private const val CHANNEL = "prayer_log_nudge"
    private const val REQUEST = 7610

    /// Twenty-five minutes after the adhan: long enough that the prayer is
    /// over, soon enough that the day has not moved on.
    private const val DELAY_MILLIS = 25 * 60 * 1000L

    fun schedule(context: Context, key: String, label: String, at: Long) {
        val prefs = PrayerSchedule.preferences(context)
        if (!prefs.getBoolean("flutter.prayer_nudge_on", true)) return
        val manager = context.getSystemService(AlarmManager::class.java)
        val intent = Intent(context, PrayerLogNudgeReceiver::class.java).apply {
            action = ACTION
            putExtra("key", key)
            putExtra("label", label)
            putExtra("day", at)
        }
        val pending = PendingIntent.getBroadcast(
            context, REQUEST, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val whenAt = at + DELAY_MILLIS
        try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()) {
                manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, whenAt, pending)
            } else {
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, whenAt, pending)
            }
        } catch (_: SecurityException) {
        }
    }

    fun cancel(context: Context) {
        val manager = context.getSystemService(AlarmManager::class.java)
        val pending = PendingIntent.getBroadcast(
            context, REQUEST,
            Intent(context, PrayerLogNudgeReceiver::class.java).apply { action = ACTION },
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        ) ?: return
        manager.cancel(pending)
        pending.cancel()
    }
}

class PrayerLogNudgeReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != PrayerLogNudge.ACTION) return
        val prefs = PrayerSchedule.preferences(context)
        if (!prefs.getBoolean("flutter.prayer_nudge_on", true)) return
        val key = intent.getStringExtra("key") ?: return
        val label = intent.getStringExtra("label") ?: "الصلاة"
        val at = intent.getLongExtra("day", 0L)
        // The prayer was recorded on any screen: nothing to ask.
        if (prayed(prefs, at, key)) return
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel("prayer_log_nudge", "تذكير بتسجيل الصلاة", NotificationManager.IMPORTANCE_DEFAULT)
                    .apply { setSound(null, null) }
            )
        }
        val open = PendingIntent.getActivity(
            context, 0,
            Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("route", "/prayer")
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            Notification.Builder(context, "prayer_log_nudge")
        else
            @Suppress("DEPRECATION") Notification.Builder(context))
            .setSmallIcon(R.drawable.ic_stat)
            .setLargeIcon(Notifications.largeIcon(context))
            .setContentTitle("هل صليت $label؟")
            .setContentText("سجّل صلاتك في مدكر")
            .setContentIntent(open)
            .setAutoCancel(true)
            .setCategory(Notification.CATEGORY_REMINDER)
        try {
            val view = android.widget.RemoteViews(context.packageName, R.layout.adhan_notification)
            view.setTextViewText(R.id.adhan_notif_title, "هل صليت $label؟")
            view.setTextViewText(R.id.adhan_notif_time, PrayerSchedule.timeLabel(at))
            view.setTextViewText(R.id.adhan_notif_line, "سجّل صلاتك في مدكر")
            view.setViewVisibility(R.id.adhan_notif_stop, android.view.View.GONE)
            view.setTextViewText(R.id.adhan_notif_open, "سجّل")
            view.setOnClickPendingIntent(R.id.adhan_notif_open, open)
            view.apply(context, android.widget.FrameLayout(context))
            builder.setCustomContentView(view).setStyle(Notification.DecoratedCustomViewStyle())
        } catch (_: Throwable) {
            // The standard title and text are already set: the plain alert shows.
        }
        try {
            manager.notify(7611, builder.build())
        } catch (_: Exception) {
        }
    }

    /// The same record the home card writes: `prayed_<year>-<month>-<day>`,
    /// a list of prayer ids for that day, with Flutter's key prefix.
    private fun prayed(
        prefs: android.content.SharedPreferences,
        at: Long,
        key: String
    ): Boolean {
        val day = Calendar.getInstance().apply { timeInMillis = if (at > 0L) at else System.currentTimeMillis() }
        val stamp = "${day.get(Calendar.YEAR)}-${day.get(Calendar.MONTH) + 1}-${day.get(Calendar.DAY_OF_MONTH)}"
        val stored = prefs.getStringSet("flutter.prayed_$stamp", null) ?: return false
        return stored.contains(key)
    }
}
