package com.example.quran_adhkar_app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.speech.tts.TextToSpeech
import java.util.Locale
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

class PrayerReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_IMSAK) {
            onImsak(context, intent)
            return
        }
        if (intent.action != ACTION_REMIND) return
        val prefs = PrayerSchedule.preferences(context)
        val now = System.currentTimeMillis()
        val at = intent.getLongExtra("at", 0)
        // An inexact alarm may be held by Android. Never send a heads-up after
        // that prayer has begun, or for a time since changed by the user.
        val prayer = PrayerSchedule.read(context).firstOrNull { it.at == at && it.key == intent.getStringExtra("key") }
        if (prayer != null && enabled(prefs, prayer.key) && at > now && at - now <= leadMillis(prefs) &&
            NotificationManagerCompat.from(context).areNotificationsEnabled()) {
            val manager = context.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                manager.createNotificationChannel(NotificationChannel(CHANNEL, "تذكير قبل الصلاة", NotificationManager.IMPORTANCE_DEFAULT))
            }
            val city = PrayerSchedule.city(context)
            val whenLabel = PrayerSchedule.timeLabel(at)
            val text = "موعد الصلاة $whenLabel" + if (city.isBlank()) "" else " · $city"
            manager.notify(7801, NotificationCompat.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_stat)
                .setLargeIcon(Notifications.largeIcon(context))
                .setContentTitle("اقترب موعد صلاة ${prayer.label}")
                .setContentText(text)
                .setContentIntent(PrayerSchedule.openPrayer(context))
                .setAutoCancel(true)
                .setDefaults(NotificationCompat.DEFAULT_SOUND)
                .build())
            // A voice, not a chime: the device's own Arabic voice says the
            // prayer's name, on the alarm stream so it is heard with the phone
            // locked. Nothing is bundled and the adhan recording is not reused.
            if (prefs.getBoolean("flutter.prayer_advance_voice", true)) {
                PrayerVoice.say(context, "اقتربت صلاة ${prayer.label}")
            }
        }
        refresh(context)
        PrayerTimesWidgetProvider.refreshAll(context)
    }

    /// The imsak reminder: its own channel, its own words, at fajr. It is not
    /// the adhan and it must never sound like it.
    private fun onImsak(context: Context, intent: Intent) {
        val prefs = PrayerSchedule.preferences(context)
        val now = System.currentTimeMillis()
        val at = intent.getLongExtra("at", 0)
        if (!prefs.getBoolean("flutter.imsak_alert", false)) return
        if (at <= now || at - now > 60_000L) return
        if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) return
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(IMSAK_CHANNEL, "الإمساك", NotificationManager.IMPORTANCE_HIGH)
            )
        }
        manager.notify(7802, NotificationCompat.Builder(context, IMSAK_CHANNEL)
            .setSmallIcon(R.drawable.ic_stat)
            .setLargeIcon(Notifications.largeIcon(context))
            .setContentTitle("الإمساك")
            .setContentText("أمسك عن الطعام، بلغنا الله رمضان")
            .setContentIntent(PrayerSchedule.openPrayer(context))
            .setAutoCancel(true)
            .setDefaults(NotificationCompat.DEFAULT_SOUND)
            .build())
        scheduleImsak(context)
    }

    companion object {
        private const val ACTION_IMSAK = "com.example.quran_adhkar_app.IMSAK"
        private const val IMSAK_CHANNEL = "imsak_notice"
        private const val IMSAK_REQUEST = 7803

        /// Schedules the next fajr as the imsak reminder, or cancels it when the
        /// switch is off.
        fun scheduleImsak(context: Context) {
            val manager = context.getSystemService(AlarmManager::class.java)
            val prefs = PrayerSchedule.preferences(context)
            val now = System.currentTimeMillis()
            val on = prefs.getBoolean("flutter.imsak_alert", false)
            val fajr = if (on) PrayerSchedule.read(context).firstOrNull { it.key == "fajr" && it.at > now } else null
            val intent = Intent(context, PrayerReminderReceiver::class.java).apply {
                action = ACTION_IMSAK
                fajr?.let { putExtra("at", it.at) }
            }
            val pending = PendingIntent.getBroadcast(context, IMSAK_REQUEST, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            manager.cancel(pending)
            if (fajr == null) return
            try {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()) {
                    manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, fajr.at, pending)
                    return
                }
            } catch (_: SecurityException) { }
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, fajr.at, pending)
        }

        private const val ACTION_REMIND = "com.example.quran_adhkar_app.BEFORE_PRAYER"
        private const val CHANNEL = "prayer_advance_notice"
        /// How long before the prayer the reminder comes, in minutes. The
        /// settings offer 10, 15, 20, 30, 45 and 60; anything else falls back to
        /// the default rather than being trusted.
        private val LEADS = setOf(10, 15, 20, 30, 45, 60)
        private const val DEFAULT_LEAD = 15
        fun leadMinutes(prefs: android.content.SharedPreferences): Int {
            val value = prefs.getInt("flutter.prayer_advance_minutes", DEFAULT_LEAD)
            return if (LEADS.contains(value)) value else DEFAULT_LEAD
        }
        fun leadMillis(prefs: android.content.SharedPreferences) =
            leadMinutes(prefs) * 60 * 1000L
        private fun enabled(prefs: android.content.SharedPreferences, key: String) =
            prefs.getBoolean("flutter.prayer_advance_enabled", false) &&
                prefs.getBoolean("flutter.settings_notif", true) &&
                prefs.getBoolean("flutter.adhan_on_$key", true)

        fun refresh(context: Context) {
            scheduleImsak(context)
            val manager = context.getSystemService(AlarmManager::class.java)
            val prefs = PrayerSchedule.preferences(context)
            val now = System.currentTimeMillis()
            val lead = leadMillis(prefs)
            val next = PrayerSchedule.read(context).firstOrNull { it.at - lead > now && enabled(prefs, it.key) }
            val intent = Intent(context, PrayerReminderReceiver::class.java).apply {
                action = ACTION_REMIND
                next?.let { putExtra("at", it.at); putExtra("key", it.key) }
            }
            val pending = PendingIntent.getBroadcast(context, 7800, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            manager.cancel(pending)
            if (next == null) return
            val at = next.at - lead
            try {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()) {
                    manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
                    return
                }
            } catch (_: SecurityException) { /* Permission changed. Use the inexact fallback. */ }
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
        }
    }
}
