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
        if (intent.action == ACTION_DUHA) {
            onDuha(context, intent)
            return
        }
        if (intent.action == ACTION_KURSI) {
            onKursi(context, intent)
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
                // The receiver returns as soon as it is done, and the process
                // may be killed before a text-to-speech engine has finished
                // starting: goAsync keeps it alive until the line is spoken.
                val pending = goAsync()
                PrayerVoice.say(context, "اقتربت صلاة ${prayer.label}") { pending.finish() }
            }
            // The next one, so a fired reminder does not leave the chain empty.
            refresh(context)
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

    /// صلاة الضحى: a reminder, not an adhan. The window is the app's own two
    /// times — a set number of minutes after sunrise, and never at or past
    /// dhuhr, which is when the forenoon ends.
    private fun onDuha(context: Context, intent: Intent) {
        val prefs = PrayerSchedule.preferences(context)
        val now = System.currentTimeMillis()
        val at = intent.getLongExtra("at", 0)
        if (!prefs.getBoolean("flutter.duha_reminder_enabled", false)) return
        if (!prefs.getBoolean("flutter.settings_notif", true)) return
        if (at <= now || at - now > 60_000L) return
        if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) return
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(DUHA_CHANNEL, "تذكير صلاة الضحى", NotificationManager.IMPORTANCE_DEFAULT)
            )
        }
        manager.notify(7805, NotificationCompat.Builder(context, DUHA_CHANNEL)
            .setSmallIcon(R.drawable.ic_stat)
            .setLargeIcon(Notifications.largeIcon(context))
            .setContentTitle("صلاة الضحى")
            .setContentText("وقت الضحى · من بعد الشروق لحد الظهر")
            .setContentIntent(PrayerSchedule.openPrayer(context))
            .setAutoCancel(true)
            .build())
        scheduleDuha(context)
    }

    /// آية الكرسي at sunrise. Sunrise is not a prayer, so it has no adhan and
    /// no reminder before it: what it gets is this, a notification that opens
    /// the ayah. Nothing is played and nothing claims to be called to prayer.
    private fun onKursi(context: Context, intent: Intent) {
        val prefs = PrayerSchedule.preferences(context)
        val now = System.currentTimeMillis()
        val at = intent.getLongExtra("at", 0)
        if (!prefs.getBoolean("flutter.kursi_on_sunrise", true)) return
        if (at <= now || at - now > 60_000L) return
        if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) return
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(KURSI_CHANNEL, "آية الكرسي عند الشروق", NotificationManager.IMPORTANCE_DEFAULT)
            )
        }
        manager.notify(7804, NotificationCompat.Builder(context, KURSI_CHANNEL)
            .setSmallIcon(R.drawable.ic_stat)
            .setLargeIcon(Notifications.largeIcon(context))
            .setContentTitle("آية الكرسي")
            .setContentText("وقت الشروق · اضغط لتقرأ آية الكرسي")
            .setContentIntent(PrayerSchedule.openAyah(context, 2, 255))
            .setAutoCancel(true)
            .build())
        scheduleKursi(context)
    }

    companion object {
        private const val ACTION_IMSAK = "com.example.quran_adhkar_app.IMSAK"
        private const val IMSAK_CHANNEL = "imsak_notice"
        private const val IMSAK_REQUEST = 7803

        /// Schedules the next ضحى reminder: sunrise plus the minutes the user
        /// chose, and dropped entirely when that would land at or after dhuhr.
        fun scheduleDuha(context: Context) {
            val manager = context.getSystemService(AlarmManager::class.java)
            val prefs = PrayerSchedule.preferences(context)
            val now = System.currentTimeMillis()
            val on = prefs.getBoolean("flutter.duha_reminder_enabled", false) &&
                prefs.getBoolean("flutter.settings_notif", true)
            val entries = PrayerSchedule.read(context)
            val sunrise = entries.firstOrNull { it.key == "sunrise" && it.at > now }
            val dhuhr = entries.firstOrNull { it.key == "dhuhr" && it.at > now }
            val lead = prefs.getInt("flutter.duha_after_sunrise_minutes", 30).let {
                if (it in setOf(20, 30, 45, 60, 90)) it else 30
            }
            val at = sunrise?.let { it.at + lead * 60 * 1000L }
            val valid = on && at != null && dhuhr != null && at < dhuhr.at - 10 * 60 * 1000L && at > now
            val intent = Intent(context, PrayerReminderReceiver::class.java).apply {
                action = ACTION_DUHA
                if (valid) putExtra("at", at)
            }
            val pending = PendingIntent.getBroadcast(context, DUHA_REQUEST, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            manager.cancel(pending)
            if (!valid) return
            try {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()) {
                    manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at!!, pending)
                    return
                }
            } catch (_: SecurityException) { }
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at!!, pending)
        }

        /// Schedules the next sunrise as the آية الكرسي notification.
        fun scheduleKursi(context: Context) {
            val manager = context.getSystemService(AlarmManager::class.java)
            val prefs = PrayerSchedule.preferences(context)
            val now = System.currentTimeMillis()
            val on = prefs.getBoolean("flutter.kursi_on_sunrise", true)
            val sunrise = if (on) PrayerSchedule.read(context).firstOrNull { it.key == "sunrise" && it.at > now } else null
            val intent = Intent(context, PrayerReminderReceiver::class.java).apply {
                action = ACTION_KURSI
                sunrise?.let { putExtra("at", it.at) }
            }
            val pending = PendingIntent.getBroadcast(context, KURSI_REQUEST, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            manager.cancel(pending)
            if (sunrise == null) return
            try {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()) {
                    manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, sunrise.at, pending)
                    return
                }
            } catch (_: SecurityException) { }
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, sunrise.at, pending)
        }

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

        private fun log(t: Throwable, what: String) =
            android.util.Log.w("AthkarAlarms", "$what scheduling failed", t)

        private const val ACTION_DUHA = "com.example.quran_adhkar_app.DUHA"
        private const val DUHA_CHANNEL = "duha_reminder"
        private const val DUHA_REQUEST = 7812
        private const val ACTION_KURSI = "com.example.quran_adhkar_app.SUNRISE_KURSI"
        private const val KURSI_CHANNEL = "kursi_sunrise"
        private const val KURSI_REQUEST = 7810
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
            // Each alarm is armed on its own: one that cannot be set must not
            // take the others, or the launch, down with it.
            try { scheduleImsak(context) } catch (t: Throwable) { log(t, "imsak") }
            try { scheduleKursi(context) } catch (t: Throwable) { log(t, "kursi") }
            try { scheduleDuha(context) } catch (t: Throwable) { log(t, "duha") }
            val manager = context.getSystemService(AlarmManager::class.java)
            val prefs = PrayerSchedule.preferences(context)
            val now = System.currentTimeMillis()
            val lead = leadMillis(prefs)
            val next = PrayerSchedule.prayed(context).firstOrNull { it.at - lead > now && enabled(prefs, it.key) }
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
