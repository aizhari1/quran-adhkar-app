package com.example.quran_adhkar_app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder

/**
 * The adhan itself: a foreground service that streams the chosen recording with
 * audio focus, offers a stop action while it plays, and owns the alarms that
 * start it.
 *
 * Three rules it keeps: it stays quiet when the phone is on silent or vibrate,
 * it stops the moment the user taps the stop action, and it never starts a
 * prayer the user switched off.
 */
class AdhanService : Service() {

    private var player: MediaPlayer? = null
    private var focus: AudioFocusRequest? = null
    private var wakeLock: android.os.PowerManager.WakeLock? = null
    private var adhanOverlay: android.view.View? = null
    private val handler = android.os.Handler(android.os.Looper.getMainLooper())
    private val silentCleanup = Runnable { stopEverything() }

    /// The alert that outlives the service. A foreground-service notification
    /// is removed the moment the service stops, which is why the notification
    /// used to flash and vanish; this one is posted separately and stays in the
    /// shade, tappable, after the adhan has ended.
    private var alertLabel: String? = null
    private var alertAt: Long = 0L

    /// True while the Sheikh El-Shaarawi dua is playing after the adhan, so the
    /// same player finishing twice does not queue it twice.
    private var duaPlaying = false
    private var volumeWatched = false

    /// The volume keys stop the adhan. A key event never reaches an app that is
    /// not on screen, so the service listens for the system's own volume change
    /// instead: any change while the adhan plays means the user reached for the
    /// keys to silence it.
    private val volumeStop = object : android.content.BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == VOLUME_CHANGED) stopEverything()
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PLAY -> {
                val url = intent.getStringExtra("url")
                val label = intent.getStringExtra("label") ?: "الصلاة"
                val at = intent.getLongExtra("at", 0).takeIf { it > 0 } ?: System.currentTimeMillis()
                // Each firing advances the schedule, even if the app stays closed.
                val alarmKey = intent.getStringExtra("key")
                val test = alarmKey == null
                val prefs = PrayerSchedule.preferences(this)
                val valid = test || (alarmKey != null && prefs.getBoolean("flutter.adhan_sound_on", true) &&
                    prefs.getBoolean("flutter.adhan_on_$alarmKey", true) &&
                    PrayerSchedule.read(this).any { it.at == at && it.key == alarmKey } &&
                    // Doze delivers inexact alarms late, and Fajr is the one
                    // that gets delayed most. Half an hour late is still the
                    // adhan; five minutes was throwing the real prayer away.
                    System.currentTimeMillis() - at < 30 * 60 * 1000L)
                val screen = valid && prefs.getBoolean("flutter.adhan_screen_on", false)
                val keyguard = getSystemService(android.app.KeyguardManager::class.java)
                val power = getSystemService(android.os.PowerManager::class.java)
                val unlocked = power.isInteractive && !keyguard.isKeyguardLocked
                startForeground(NOTIFICATION_ID, buildNotification(label, at, screenAlert = screen && !test,
                    // The platform decides whether a full-screen intent is
                    // used; withholding it whenever the phone happened to be
                    // unlocked is what left the user with nothing to open.
                    fullScreen = screen && !test))
                alertLabel = label
                alertAt = at
                if (!test) {
                    refresh(this)
                    PrayerTimesWidgetProvider.refreshAll(this)
                }
                if (!valid) {
                    stopEverything()
                    return START_NOT_STICKY
                }
                if (screen && unlocked && android.provider.Settings.canDrawOverlays(this)) {
                    showAdhanOverlay(label, at)
                } else if (screen && (test || unlocked)) {
                    // Unlocked and unable to draw the card: open the alarm's own
                    // screen, which is what the reference app does too. Android
                    // may refuse a background start; the notification is the
                    // fallback and it now survives.
                    try { startActivity(adhanScreenIntent(label, at)) } catch (_: Exception) {}
                }
                postAlert(label, at, playing = true)
                duaPlaying = false
                // The follow-up that asks whether he prayed, only if he did not
                // record it. Cancelled and re-armed with each adhan.
                PrayerLogNudge.cancel(this)
                if (!test) PrayerLogNudge.schedule(this, alarmKey!!, label, at)
                play(url)
            }
            ACTION_STOP -> stopEverything()
        }
        return START_NOT_STICKY
    }

    // ------------------------------------------------------------------ audio

    private fun play(url: String?) {
        if (url.isNullOrEmpty()) {
            stopEverything()
            return
        }
        val audio = getSystemService(AUDIO_SERVICE) as AudioManager
        // The adhan is an alarm, not a notification: it plays on the alarm
        // stream, which is why the phone being on silent no longer silences it.
        // The one setting that still wins is the alarm volume itself — if the user
        // has turned alarms to zero, the phone is telling us not to sound.
        if (audio.getStreamVolume(AudioManager.STREAM_ALARM) == 0) {
            // Silent or vibrate: nothing plays, and the alert that was just
            // posted stays in the shade for the user to find later. The
            // service has nothing left to do, so it stops now rather than
            // lingering and then taking the notification with it.
            stopEverything()
            return
        }
        handler.removeCallbacks(silentCleanup)
        requestFocus(audio)
        watchVolume()
        acquireWakeLock()
        player?.release()
        player = MediaPlayer().apply {
            setWakeMode(applicationContext, android.os.PowerManager.PARTIAL_WAKE_LOCK)
            setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            try {
                if (url.startsWith(ASSET_SCHEME)) {
                    // A bundled file: the APK's own asset, opened directly so
                    // the same copy the app previews is the one that plays.
                    assets.openFd("flutter_assets/" + url.removePrefix(ASSET_SCHEME)).use { fd ->
                        setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
                    }
                } else {
                    setDataSource(url)
                }
                setOnCompletionListener { finished() }
                setOnErrorListener { _, _, _ ->
                    stopEverything()
                    true
                }
                setOnPreparedListener { start() }
                prepareAsync()
            } catch (_: Exception) {
                stopEverything()
            }
        }
    }

    /// The recording ended on its own. If he turned on the dua, it follows the
    /// adhan on the same player — so the stop action, the volume keys and the
    /// audio-focus loss all end it exactly the way they end the adhan.
    private fun finished() {
        if (!duaPlaying &&
            PrayerSchedule.preferences(this).getBoolean("flutter.sharawy_dua_on", false)
        ) {
            duaPlaying = true
            play(ASSET_SCHEME + DUA_ASSET)
            return
        }
        stopEverything()
    }

    private fun watchVolume() {
        if (volumeWatched) return
        try {
            val filter = android.content.IntentFilter(VOLUME_CHANGED)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(volumeStop, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                registerReceiver(volumeStop, filter)
            }
            volumeWatched = true
        } catch (_: Exception) {
        }
    }

    private fun unwatchVolume() {
        if (!volumeWatched) return
        volumeWatched = false
        try { unregisterReceiver(volumeStop) } catch (_: Exception) {}
    }

    private fun requestFocus(audio: AudioManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Transient *exclusive*: a music app has to stop for the adhan, not
            // duck under it until the adhan is inaudible.
            val request = AudioFocusRequest.Builder(
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE
            )
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                .setOnAudioFocusChangeListener { change ->
                    if (change == AudioManager.AUDIOFOCUS_LOSS) stopEverything()
                }
                .build()
            focus = request
            audio.requestAudioFocus(request)
        } else {
            @Suppress("DEPRECATION")
            audio.requestAudioFocus(
                null,
                AudioManager.STREAM_ALARM,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT
            )
        }
    }

    /// A partial wake lock for as long as the adhan plays: the CPU must not go
    /// back to sleep mid-recording because the screen went off. It is released
    /// in stopEverything, and it carries its own timeout so a crash cannot
    /// leave the phone awake.
    private fun acquireWakeLock() {
        if (wakeLock?.isHeld == true) return
        try {
            val power = getSystemService(POWER_SERVICE) as android.os.PowerManager
            wakeLock = power.newWakeLock(
                android.os.PowerManager.PARTIAL_WAKE_LOCK,
                "quran_adhkar_app:adhan"
            ).apply {
                setReferenceCounted(false)
                acquire(15 * 60 * 1000L)
            }
        } catch (_: Exception) {
        }
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) wakeLock?.release()
        } catch (_: Exception) {
        }
        wakeLock = null
    }

    private fun abandonFocus() {
        val audio = getSystemService(AUDIO_SERVICE) as AudioManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focus?.let { audio.abandonAudioFocusRequest(it) }
        } else {
            @Suppress("DEPRECATION")
            audio.abandonAudioFocus(null)
        }
        focus = null
    }

    private fun stopEverything() {
        handler.removeCallbacks(silentCleanup)
        unwatchVolume()
        duaPlaying = false
        dismissAdhanOverlay()
        try {
            player?.stop()
        } catch (_: Exception) {
        }
        player?.release()
        player = null
        abandonFocus()
        releaseWakeLock()
        // The foreground notification goes with the service; the alert stays,
        // now pointing at the prayer screen so a tap after the adhan still
        // lands somewhere useful.
        val label = alertLabel
        val at = alertAt
        stopForeground(true)
        if (label != null) postAlert(label, at, playing = false)
        stopSelf()
    }

    /// Posts the alert that survives the service: dismissable, taps through to
    /// the adhan screen while it plays and to the prayer screen afterwards.
    private fun postAlert(label: String, at: Long, playing: Boolean) {
        try {
            ensureChannels()
            val open = PendingIntent.getActivity(
                this,
                if (playing) 2 else 3,
                if (playing) adhanScreenIntent(label, at)
                else Intent(this, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                    putExtra("route", "/prayer")
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val builder = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                Notification.Builder(this, ALARM_CHANNEL)
            else
                @Suppress("DEPRECATION") Notification.Builder(this))
                .setSmallIcon(R.drawable.ic_stat)
                .setLargeIcon(Notifications.largeIcon(this))
                .setContentTitle(if (playing) "الأذان — $label" else "أذان $label")
                .setContentText(
                    PrayerSchedule.timeLabel(at) +
                        if (playing) "" else " · اضغط لفتح الصلاة"
                )
                .setContentIntent(open)
                .setAutoCancel(true)
                .setOngoing(false)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setCategory(Notification.CATEGORY_ALARM)
            val stop = PendingIntent.getService(
                this,
                1,
                Intent(this, AdhanService::class.java).apply { action = ACTION_STOP },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            if (playing) {
                builder.addAction(Notification.Action.Builder(null, "إيقاف", stop).build())
            }
            // The alert wears the app's own card where the phone allows it.
            // The standard title, text and stop action stay on the notification
            // either way, so a phone that refuses a custom layout shows the
            // plain alert rather than an empty box.
            val custom = customView(label, at, playing, open, stop)
            if (custom != null) {
                builder.setCustomContentView(custom)
                    .setStyle(Notification.DecoratedCustomViewStyle())
            }
            (getSystemService(NOTIFICATION_SERVICE) as NotificationManager)
                .notify(ALERT_ID, builder.build())
        } catch (_: Exception) {
        }
    }

    /// The adhan alert drawn in مدكر's own colours: dark green card, gold
    /// title, the time beside it, and the two controls he would reach for.
    ///
    /// It is inflated once here on purpose. A phone that will not take the
    /// layout fails at this point, and the caller then posts the plain alert
    /// instead of a card that would have shown nothing.
    private fun customView(
        label: String,
        at: Long,
        playing: Boolean,
        open: PendingIntent,
        stop: PendingIntent
    ): android.widget.RemoteViews? = try {
        val view = android.widget.RemoteViews(packageName, R.layout.adhan_notification)
        val place = PrayerSchedule.preferences(this).getString("flutter.place", null)
        view.setTextViewText(
            R.id.adhan_notif_title,
            if (label == "تجربة") "تجربة الأذان" else "الأذان — $label"
        )
        view.setTextViewText(R.id.adhan_notif_time, if (at > 0L) PrayerSchedule.timeLabel(at) else "")
        view.setTextViewText(
            R.id.adhan_notif_line,
            if (playing) listOfNotNull("حان وقت الصلاة", place?.takeIf { it.isNotBlank() })
                .joinToString(" · ")
            else listOfNotNull("اضغط لفتح الصلاة", place?.takeIf { it.isNotBlank() })
                .joinToString(" · ")
        )
        view.setOnClickPendingIntent(R.id.adhan_notif_open, open)
        if (playing) {
            view.setOnClickPendingIntent(R.id.adhan_notif_stop, stop)
        } else {
            // Nothing left to stop once the adhan has ended, so the control
            // goes rather than sitting there doing nothing.
            view.setViewVisibility(R.id.adhan_notif_stop, android.view.View.GONE)
        }
        // Inflate it now: a layout this phone will not accept throws here,
        // which is the moment to fall back.
        view.apply(this, android.widget.FrameLayout(this))
        view
    } catch (_: Throwable) {
        null
    }

    /// The two channels this service uses. Android fixes a channel's sound when
    /// it is created, so they are made once, here, and both are silent: the
    /// adhan is played by the service itself, not by the notification.
    private fun ensureChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "الأذان شغال", NotificationManager.IMPORTANCE_LOW)
                .apply { setSound(null, null) }
        )
        manager.createNotificationChannel(
            NotificationChannel(ALARM_CHANNEL, "شاشة الأذان وقت الصلاة", NotificationManager.IMPORTANCE_HIGH)
                .apply {
                    setSound(null, null)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    // Do Not Disturb: the channel asks to bypass it, which the
                    // platform only honours once the user has given the app
                    // notification-policy access in system settings. Asking
                    // without that access throws, so it is guarded.
                    try {
                        if (manager.isNotificationPolicyAccessGranted) setBypassDnd(true)
                    } catch (_: Exception) {
                    }
                }
        )
    }

    private fun showAdhanOverlay(label: String, at: Long) {
        dismissAdhanOverlay()
        try {
            val manager = getSystemService(android.view.WindowManager::class.java)
            val themed = android.view.ContextThemeWrapper(this, android.R.style.Theme_Material_NoActionBar)
            val view = android.view.LayoutInflater.from(themed).inflate(R.layout.adhan_screen, null)
            view.findViewById<android.widget.TextView>(R.id.adhan_screen_prayer).text =
                if (label == "تجربة") "تجربة الأذان" else "صلاة $label"
            view.findViewById<android.widget.TextView>(R.id.adhan_screen_time).text = PrayerSchedule.timeLabel(at)
            val date = HijriDate.today(this)
            view.findViewById<android.widget.TextView>(R.id.adhan_screen_date).text =
                "${date.weekday} · ${date.hijri.removeSuffix(" ه")} هـ"
            // This view is inflated here and not by a launcher, so it can wear
            // the app's own Arabic face.
            try {
                val face = android.graphics.Typeface.createFromAsset(assets, "fonts/Amiri-Bold.ttf")
                for (id in listOf(R.id.adhan_screen_prayer, R.id.adhan_screen_dua, R.id.adhan_screen_dua_tail)) {
                    view.findViewById<android.widget.TextView>(id).typeface = face
                }
            } catch (_: Exception) { /* The system face stays. */ }
            view.findViewById<android.widget.TextView>(R.id.stop_adhan_screen).setOnClickListener { stopEverything() }
            view.findViewById<android.widget.TextView>(R.id.dismiss_adhan_screen).setOnClickListener { dismissAdhanOverlay() }
            @Suppress("DEPRECATION")
            val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                android.view.WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                else android.view.WindowManager.LayoutParams.TYPE_PHONE
            manager.addView(view, android.view.WindowManager.LayoutParams(
                android.view.WindowManager.LayoutParams.MATCH_PARENT,
                android.view.WindowManager.LayoutParams.MATCH_PARENT, type,
                android.view.WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
                android.graphics.PixelFormat.TRANSLUCENT))
            adhanOverlay = view
        } catch (_: Exception) { /* Permission revoked or app overlays blocked. Notification stays. */ }
    }

    private fun dismissAdhanOverlay() {
        val view = adhanOverlay ?: return
        adhanOverlay = null
        try { getSystemService(android.view.WindowManager::class.java).removeView(view) } catch (_: Exception) {}
    }

    override fun onDestroy() {
        unwatchVolume()
        dismissAdhanOverlay()
        handler.removeCallbacks(silentCleanup)
        player?.release()
        player = null
        if (focus != null) abandonFocus()
        super.onDestroy()
    }

    // ---------------------------------------------------------------- alarms

    // ---------------------------------------------------------- notification

    /// The alarm's screen is the app's own: a route on MainActivity carrying
    /// what the page prints, not a second native screen.
    private fun adhanScreenIntent(label: String, at: Long) =
        Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("route", adhanRoute(label, at))
        }

    private fun adhanRoute(label: String, at: Long): String {
        val prefs = PrayerSchedule.preferences(this)
        val place = prefs.getString("flutter.place", null)
        val reciter = prefs.getString("flutter.adhan_voice_name", null)
        val params = StringBuilder("/adhan?label=")
            .append(android.net.Uri.encode(label))
            .append("&at=").append(at)
        if (!place.isNullOrEmpty()) {
            params.append("&place=").append(android.net.Uri.encode(place))
        }
        if (!reciter.isNullOrEmpty()) {
            params.append("&reciter=").append(android.net.Uri.encode(reciter))
        }
        return params.toString()
    }

    private fun buildNotification(label: String, at: Long = 0L, screenAlert: Boolean = false, fullScreen: Boolean = false): Notification {
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "الأذان شغال",
                NotificationManager.IMPORTANCE_LOW
            ).apply { setSound(null, null) }
            manager.createNotificationChannel(channel)
            manager.createNotificationChannel(NotificationChannel(ALARM_CHANNEL,
                "شاشة الأذان وقت الصلاة", NotificationManager.IMPORTANCE_HIGH).apply {
                setSound(null, null)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            })
        }
        val open = PendingIntent.getActivity(
            this,
            0,
            if (at > 0L) adhanScreenIntent(label, at) else Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val stop = PendingIntent.getService(
            this,
            1,
            Intent(this, AdhanService::class.java).apply { action = ACTION_STOP },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            Notification.Builder(this, if (screenAlert) ALARM_CHANNEL else CHANNEL_ID)
        else
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        if (screenAlert) {
            builder.setCategory(Notification.CATEGORY_ALARM)
                .setPriority(Notification.PRIORITY_HIGH)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
            // The platform presents a heads-up instead where full-screen use
            // isn't granted or the device is actively being used.
            if (fullScreen) builder.setFullScreenIntent(open, true)
        }
        return builder
            .setContentTitle("الأذان — $label")
            .setSmallIcon(R.drawable.ic_stat)
            .setContentIntent(open)
            .setContentText(if (at > 0L) PrayerSchedule.timeLabel(at) else "")
            .addAction(
                Notification.Action.Builder(null, "إيقاف", stop).build()
            )
            .setOngoing(true)
            .build()
    }

    companion object {
        const val ACTION_PLAY = "com.example.quran_adhkar_app.ADHAN_PLAY"
        const val ACTION_STOP = "com.example.quran_adhkar_app.ADHAN_STOP"

        private const val CHANNEL_ID = "adhan_playing"
        private const val ALARM_CHANNEL = "adhan_screen_alarm"
        private const val ASSET_SCHEME = "asset:"
        private const val VOLUME_CHANGED = "android.media.VOLUME_CHANGED_ACTION"

        /// The Sheikh El-Shaarawi dua he sent, bundled beside the adhan voices.
        private const val DUA_ASSET = "adhan/sharawy_doaa.mp3"
        private const val NOTIFICATION_ID = 7301

        /// The alert that outlives the service, so it is still there when the user
        /// unlocks the phone.
        private const val ALERT_ID = 7302
        private const val ALARM_ID_BASE = 7400

        /** Keep a single next alarm. Re-arm after firing or if the schedule changes. */
        fun refresh(context: Context) {
            val prefs = PrayerSchedule.preferences(context)
            val manager = context.getSystemService(AlarmManager::class.java)
            // Clean up the five separate alarms older versions could leave behind.
            for (id in ALARM_ID_BASE until ALARM_ID_BASE + 10) {
                for (action in listOf<String?>(null, ACTION_PLAY)) {
                    val old = PendingIntent.getService(
                        context, id, Intent(context, AdhanService::class.java).setAction(action),
                        PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
                    if (old != null) { manager.cancel(old); old.cancel() }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val previous = PendingIntent.getForegroundService(
                            context, id, Intent(context, AdhanService::class.java).setAction(action),
                            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
                        if (previous != null) { manager.cancel(previous); previous.cancel() }
                    }
                }
            }
            if (!prefs.getBoolean("flutter.adhan_sound_on", true)) return
            val voice = prefs.getString("flutter.adhan_voice_url", null) ?: return
            val now = System.currentTimeMillis()
            val next = PrayerSchedule.prayed(context).firstOrNull {
                it.at > now && prefs.getBoolean("flutter.adhan_on_${it.key}", true)
            } ?: return
            val url = if (next.key == "fajr") prefs.getString("flutter.adhan_fajr_url", voice) else voice
            val intent = Intent(context, AdhanService::class.java).apply {
                action = ACTION_PLAY
                putExtra("url", url)
                putExtra("label", next.label)
                putExtra("key", next.key)
                putExtra("at", next.at)
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val alarm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                PendingIntent.getForegroundService(context, ALARM_ID_BASE, intent, flags)
            else PendingIntent.getService(context, ALARM_ID_BASE, intent, flags)
            try {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()) {
                    // An alarm clock is the one alarm Doze and vendor battery
                    // savers do not hold back or batch.
                    manager.setAlarmClock(
                        AlarmManager.AlarmClockInfo(next.at, PrayerSchedule.openPrayer(context)),
                        alarm)
                    return
                }
            } catch (_: SecurityException) { /* The exact-alarm permission changed. */ }
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.at, alarm)
        }

        /** «جرّب الأذان دلوقتي»: play the chosen voice now, through the same
         *  service the alarm uses, so the test exercises the real path. */
        fun playNow(context: Context, url: String, label: String) {
            val intent = Intent(context, AdhanService::class.java).apply {
                action = ACTION_PLAY
                putExtra("url", url)
                putExtra("label", label)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, AdhanService::class.java))
        }
    }
}
