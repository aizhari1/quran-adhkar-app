package com.example.quran_adhkar_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder

/**
 * Plays one ayah's recitation straight from the home-screen widget.
 *
 * A widget cannot play audio itself, but a broadcast receiver can start this
 * service, and a foreground service can hold a MediaPlayer - that is the same
 * route the adhan already takes. The URL is the one the app cached for that
 * ayah, because the recitation link comes from Quran.com's API and the widget
 * must not do network lookups of its own.
 */
class AyahAudioService : Service() {

    private var player: MediaPlayer? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PLAY -> {
                val url = intent.getStringExtra("url")
                val label = intent.getStringExtra("label") ?: "تلاوة الآية"
                if (url.isNullOrEmpty()) {
                    stopSelf()
                    return START_NOT_STICKY
                }
                startForeground(NOTIFICATION_ID, buildNotification(label))
                play(url)
            }
            ACTION_STOP -> stopEverything()
        }
        return START_NOT_STICKY
    }

    private fun play(url: String) {
        player?.release()
        player = MediaPlayer().apply {
            setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
            try {
                setDataSource(url)
                setOnCompletionListener { stopEverything() }
                setOnErrorListener { _, _, _ ->
                    android.widget.Toast.makeText(applicationContext,
                        "التلاوة محتاجة نت", android.widget.Toast.LENGTH_SHORT).show()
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

    private fun buildNotification(label: String): Notification {
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "تلاوة الآية",
                NotificationManager.IMPORTANCE_LOW
            )
            manager.createNotificationChannel(channel)
        }
        val stop = PendingIntent.getService(
            this,
            1,
            Intent(this, AyahAudioService::class.java).setAction(ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle(label)
            .setSmallIcon(R.drawable.ic_stat)
            .setLargeIcon(Notifications.largeIcon(this))
            .setOngoing(true)
            .addAction(Notification.Action.Builder(null, "إيقاف", stop).build())
            .build()
    }

    private fun stopEverything() {
        player?.let {
            try {
                if (it.isPlaying) it.stop()
            } catch (_: Exception) {
            }
            it.release()
        }
        player = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    override fun onDestroy() {
        player?.release()
        player = null
        onStopped?.invoke()
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL_ID = "ayah_audio"
        private const val NOTIFICATION_ID = 7412
        const val ACTION_PLAY = "com.example.quran_adhkar_app.AYAH_PLAY"
        const val ACTION_STOP = "com.example.quran_adhkar_app.AYAH_STOP"

        /** Lets the unlock card put its button back when playback ends. */
        var onStopped: (() -> Unit)? = null

        fun stop(context: Context) {
            try {
                context.startService(
                    Intent(context, AyahAudioService::class.java).setAction(ACTION_STOP))
            } catch (_: Exception) {
            }
        }

        fun play(context: Context, url: String, label: String) {
            val intent = Intent(context, AyahAudioService::class.java).apply {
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
    }
}
