package com.example.quran_adhkar_app

import android.app.AppOpsManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat

/**
 * A cover over the three apps the user scrolls, switched on only while one of them is
 * in front.
 *
 * This is groundwork, not a shipped mode: nothing in the app turns it on yet,
 * and the screen that will is behind a preview route.
 *
 * Why a cover and not a blur: an overlay window cannot sample the pixels behind
 * it. Real blur of another app's content needs MediaProjection (capture), which
 * costs frames and battery and is measured separately. What this service draws
 * is an opaque curtain — honest, instant, and free of the capture cost. Calling
 * it a blur in the UI would be a lie, so the UI must say «غطاء».
 */
class ScreenCoverService : Service() {

    companion object {
        const val ACTION_START = "com.example.quran_adhkar_app.SCREEN_COVER_START"
        const val ACTION_STOP = "com.example.quran_adhkar_app.SCREEN_COVER_STOP"

        private const val CHANNEL_ID = "screen_cover"
        private const val NOTIFICATION_ID = 4712

        /** The apps he named. TikTok ships under several package names. */
        val WATCHED = setOf(
            "com.facebook.katana",
            "com.facebook.lite",
            "com.instagram.android",
            "com.zhiliaoapp.musically",
            "com.ss.android.ugc.trindia",
            "com.zhiliaoapp.musically.go",
        )

        @Volatile
        var running = false
            private set

        /** Whether the user granted «الوصول للاستخدام» in system settings. */
        fun hasUsageAccess(context: Context): Boolean {
            val ops = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                ops.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    android.os.Process.myUid(),
                    context.packageName,
                )
            } else {
                @Suppress("DEPRECATION")
                ops.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    android.os.Process.myUid(),
                    context.packageName,
                )
            }
            return mode == AppOpsManager.MODE_ALLOWED
        }

        fun hasOverlay(context: Context): Boolean = Settings.canDrawOverlays(context)

        fun start(context: Context) {
            val intent = Intent(context, ScreenCoverService::class.java).setAction(ACTION_START)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.startService(
                Intent(context, ScreenCoverService::class.java).setAction(ACTION_STOP)
            )
        }

        /** on / waiting / off, read from the service, never from a preference. */
        fun status(context: Context): String = when {
            running -> "on"
            else -> "off"
        }
    }

    private var windowManager: WindowManager? = null
    private var cover: View? = null
    private var shown = false
    private val handler = Handler(Looper.getMainLooper())

    private val tick = object : Runnable {
        override fun run() {
            try {
                val wanted = watchedAppInFront()
                if (wanted != null && !shown) showCover()
                if (wanted == null && shown) hideCover()
            } catch (_: Exception) {
                // A vendor ROM may refuse usage events; the cover simply stays off.
            }
            handler.postDelayed(this, 1200)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            teardown()
            return START_NOT_STICKY
        }
        startForeground(NOTIFICATION_ID, buildNotification())
        if (!hasUsageAccess(this)) {
            // Without usage access we cannot tell what is in front, and guessing
            // would cover the screen at the wrong time.
            teardown()
            return START_NOT_STICKY
        }
        running = true
        handler.removeCallbacks(tick)
        handler.post(tick)
        return START_STICKY
    }

    /** The watched package in front, or null. */
    private fun watchedAppInFront(): String? {
        val usage = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val events: UsageEvents = usage.queryEvents(now - 6000, now)
        var last: String? = null
        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND ||
                event.eventType == UsageEvents.Event.ACTIVITY_RESUMED
            ) {
                last = event.packageName
            }
        }
        return last?.takeIf { it in WATCHED }
    }

    private fun showCover() {
        if (cover != null) return
        val manager = (getSystemService(Context.WINDOW_SERVICE) as WindowManager)
        windowManager = manager
        val density = resources.displayMetrics.density
        val view = FrameLayout(this).apply {
            val scrim = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(0xFF0E120F.toInt(), 0xFF151B16.toInt()),
            )
            background = scrim
            addView(
                TextView(this@ScreenCoverService).apply {
                    text = "الغطاء شغّال\nافتح التطبيق من جديد عشان تكمّل، أو اقفله من التطبيق"
                    setTextColor(0xFFEFEBE0.toInt())
                    textSize = 14f
                    gravity = Gravity.CENTER
                },
                FrameLayout.LayoutParams(
                    FrameLayout.LayoutParams.WRAP_CONTENT,
                    FrameLayout.LayoutParams.WRAP_CONTENT,
                    Gravity.CENTER,
                ).apply { topMargin = (48 * density).toInt() },
            )
        }
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_SYSTEM_ALERT,
            // Touch passes through: this is a curtain, not a lock. The user must
            // always be able to leave the app the user is in.
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        )
        try {
            manager.addView(view, params)
            cover = view
            shown = true
        } catch (_: Exception) {
            cover = null
            shown = false
        }
    }

    private fun hideCover() {
        val view = cover ?: return
        try {
            windowManager?.removeView(view)
        } catch (_: Exception) {
        }
        cover = null
        shown = false
    }

    private fun buildNotification(): android.app.Notification {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "غطاء التصفح",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "بيشتغل بس وقت ما واحد من التطبيقات المختارة في المقدمة."
                    setShowBadge(false)
                },
            )
        }
        val open = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat)
            .setLargeIcon(Notifications.largeIcon(this))
            .setContentTitle("غطاء التصفح شغّال")
            .setContentText("بيغطي الشاشة وقت ما فيسبوك أو إنستجرام أو تيك توك في المقدمة.")
            .setOngoing(true)
            .setShowWhen(false)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(open)
            .build()
    }

    private fun teardown() {
        running = false
        handler.removeCallbacks(tick)
        hideCover()
        stopForeground(true)
        stopSelf()
    }

    override fun onDestroy() {
        running = false
        handler.removeCallbacks(tick)
        hideCover()
        super.onDestroy()
    }
}
