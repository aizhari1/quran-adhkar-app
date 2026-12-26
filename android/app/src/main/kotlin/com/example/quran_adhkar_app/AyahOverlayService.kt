package com.example.quran_adhkar_app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import org.json.JSONArray
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView

/**
 * The ayah at unlock. A foreground service is the only way to hear the unlock
 * while the app is closed on modern Android, so it carries a quiet ongoing
 * notification and does nothing else until the phone is unlocked.
 */
class AyahOverlayService : Service() {

    private var overlay: View? = null
    private var unlocked = false

    private val unlockReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == Intent.ACTION_USER_PRESENT) showAyah()
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        startForeground(NOTIFICATION_ID, buildNotification())
        scheduleAdhanAlarms()
        val filter = IntentFilter(Intent.ACTION_USER_PRESENT)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(unlockReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(unlockReceiver, filter)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_SHOW_AYAH -> {
                // «جرّب دلوقتي»: draw the same card the unlock draws, right
                // now, so the grants can be checked without locking the phone.
                showAyah()
            }
            ACTION_SHOW_SET -> {
                val label = intent.getStringExtra("label") ?: "أذكار"
                showCard(
                    body = "حان وقت $label",
                    reference = "افتح التطبيق وابدأ بالترتيب",
                )
                scheduleAdhanAlarms()
            }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        try {
            unregisterReceiver(unlockReceiver)
        } catch (_: Exception) {
        }
        hideAyah()
        super.onDestroy()
    }

    /** The next ayah from the pool the app wrote, so the card is not the same
     *  line every unlock. */
    private fun poolItems(): List<AyahCardItem> {
        val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
        val raw = prefs.getString("flutter.ayah_overlay_rotate_pool", null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            (0 until array.length()).mapNotNull { i ->
                val o = array.optJSONObject(i) ?: return@mapNotNull null
                val text = o.optString("t")
                if (text.isBlank()) return@mapNotNull null
                AyahCardItem(
                    text = text,
                    reference = o.optString("r"),
                    surahName = o.optString("n"),
                    ayahNumber = o.optInt("a", 0),
                    tafsir = o.optString("f"),
                )
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun nextAyah(): Pair<String, String>? {
        val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
        // The overlay rotates through its own pool. The home-screen widget
        // writes the ayah it is showing into a different key, and it rewrites
        // that key every time it updates: reading it here meant the overlay
        // showed the widget's single ayah at every unlock and never moved.
        val raw = prefs.getString("flutter.ayah_overlay_rotate_pool", null)
            ?: prefs.getString("flutter.ayah_overlay_pool", null)
        if (raw.isNullOrBlank()) {
            val text = prefs.getString("flutter.ayah_overlay_text", null) ?: return null
            return text to (prefs.getString("flutter.ayah_overlay_ref", "") ?: "")
        }
        return try {
            val array = JSONArray(raw)
            if (array.length() == 0) return null
            val last = prefs.getInt("flutter.ayah_overlay_last", -1)
            val index = (last + 1) % array.length()
            prefs.edit().putInt("flutter.ayah_overlay_last", index).apply()
            val item = array.getJSONObject(index)
            item.getString("t") to item.getString("r")
        } catch (e: Exception) {
            null
        }
    }

    /** The card: deep olive, the ayah in the app's own cream, tap to dismiss. */
    /// The ayah on the card, as an in-app route, so tapping the card opens that
    /// ayah instead of only dismissing it.
    private var currentRoute: String? = null

    private fun routeFor(reference: String): String? {
        val parts = reference.trim().split(":")
        if (parts.size != 2) return null
        val surah = parts[0].trim().toIntOrNull() ?: return null
        val ayah = parts[1].trim().toIntOrNull() ?: return null
        return "/ayah?surah=$surah&ayah=$ayah"
    }

    private fun showAyah() {
        val items = poolItems()
        if (items.isEmpty()) {
            val next = nextAyah() ?: return
            currentRoute = routeFor(next.second)
            showCard(next.first, next.second)
            return
        }
        val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
        val index = ((prefs.getInt("flutter.ayah_overlay_last", -1)) + 1).mod(items.size)
        prefs.edit().putInt("flutter.ayah_overlay_last", index).apply()
        showItem(items[index], index to items.size)
    }

    /** The designed card: our ground, our band, the ayah, its reference, the
     *  letter count and the Muyassar tafsir. */
    private fun showItem(item: AyahCardItem, position: Pair<Int, Int>) {
        if (!Settings.canDrawOverlays(this) || overlay != null) return
        currentRoute = routeFor(item.reference)
        val items = poolItems()
        val card = AyahCard.build(
            this,
            item,
            position,
            onPrev = {
                if (items.isNotEmpty()) {
                    val i = (position.first - 1 + items.size) % items.size
                    hideAyah()
                    showItem(items[i], i to items.size)
                }
            },
            onNext = {
                if (items.isNotEmpty()) {
                    val i = (position.first + 1) % items.size
                    hideAyah()
                    showItem(items[i], i to items.size)
                }
            },
            onShare = { share(item) },
            onOpen = { openRoute(currentRoute) },
        )
        addOverlay(card)
    }

    private fun share(item: AyahCardItem) {
        try {
            val text = "${item.text}\n${item.surahName} · ${item.ayahNumber}"
            startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, text)
            }, "مشاركة الآية").apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) })
        } catch (_: Exception) {
        }
    }

    private fun openRoute(route: String?) {
        hideAyah()
        if (route == null) return
        try {
            startActivity(Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("route", route)
            })
        } catch (_: Exception) {
        }
    }

    /// A non-ayah card (the adhkar set notice) uses the same frame, with the
    /// line where the ayah would be and nothing else.
    private fun showCard(body: String, reference: String) {
        if (!Settings.canDrawOverlays(this) || overlay != null) return
        val card = AyahCard.build(
            this,
            AyahCardItem(
                text = body,
                reference = reference,
                surahName = "",
                ayahNumber = 0,
                tafsir = "",
            ),
            null,
            onPrev = {},
            onNext = {},
            onShare = {},
            onOpen = { openRoute(currentRoute) },
        )
        addOverlay(card)
    }

    /// Puts the card in its own small window over the screen: only as wide and
    /// as tall as the card, so the apps behind it stay visible and usable.
    private fun addOverlay(card: View) {
        val manager = getSystemService(WINDOW_SERVICE) as WindowManager
        val metrics = resources.displayMetrics
        val width = (metrics.widthPixels * 0.86f).toInt()
        val params = WindowManager.LayoutParams(
            width,
            WindowManager.LayoutParams.WRAP_CONTENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_SYSTEM_ALERT,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        )
        params.gravity = Gravity.CENTER
        try {
            // Tapping outside the card, or waiting, dismisses it: the card must
            // never be something he has to fight to get out of.
            card.setOnTouchListener { _, event ->
                if (event.action == android.view.MotionEvent.ACTION_OUTSIDE) {
                    hideAyah()
                    true
                } else false
            }
            manager.addView(card, params)
            overlay = card
            unlocked = true
            handler.removeCallbacksAndMessages(null)
            handler.postDelayed({ hideAyah() }, 25_000)
        } catch (_: Exception) {
            overlay = null
        }
    }

    private fun hideAyah() {
        handler.removeCallbacksAndMessages(null)
        val view = overlay ?: return
        try {
            (getSystemService(WINDOW_SERVICE) as WindowManager).removeView(view)
        } catch (_: Exception) {
        }
        overlay = null
        unlocked = false
    }

    /** Fajr and asr from the app's own calculation: the morning set at fajr, the
     *  evening set at asr, each scheduled as its next occurrence. */
    private fun scheduleAdhanAlarms() {
        val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
        val raw = prefs.getString("flutter.widget_prayers", null) ?: return
        val manager = getSystemService(ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()
        val slots = listOf(
            Triple("الفجر", "أذكار الصباح", 7001),
            Triple("العصر", "أذكار المساء", 7002),
        )
        for ((prayer, label, id) in slots) {
            var best = Long.MAX_VALUE
            try {
                val array = JSONArray(raw)
                for (i in 0 until array.length()) {
                    val item = array.getJSONObject(i)
                    if (item.getString("n") == prayer) {
                        val t = item.getLong("t")
                        if (t > now && t < best) best = t
                    }
                }
            } catch (_: Exception) {
            }
            if (best == Long.MAX_VALUE) continue
            val intent = Intent(this, AyahOverlayService::class.java).apply {
                action = ACTION_SHOW_SET
                putExtra("label", label)
            }
            val pending = PendingIntent.getService(
                this,
                id,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            manager.set(AlarmManager.RTC_WAKEUP, best, pending)
        }
    }

    private fun buildNotification(): Notification {
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "آية عند فتح القفل",
                    NotificationManager.IMPORTANCE_MIN
                )
            )
        }
        val open = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java).apply {
                currentRoute?.let { putExtra("route", it) }
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            Notification.Builder(this, CHANNEL_ID)
        else
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        return builder
            .setContentTitle("آية عند فتح القفل")
            .setContentText("تظهر آية كل ما تفتح القفل")
            .setSmallIcon(R.drawable.ic_stat)
            .setLargeIcon(Notifications.largeIcon(this))
            .setContentIntent(open)
            .setOngoing(true)
            .build()
    }

    companion object {
        private const val CHANNEL_ID = "ayah_overlay"
        private const val NOTIFICATION_ID = 4211
        const val ACTION_STOP = "com.example.quran_adhkar_app.STOP_AYAH_OVERLAY"
        const val ACTION_SHOW_SET = "com.example.quran_adhkar_app.SHOW_ADHKAR_SET"
        const val ACTION_SHOW_AYAH = "com.example.quran_adhkar_app.SHOW_AYAH_NOW"

        fun start(context: Context) {
            val intent = Intent(context, AyahOverlayService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        /** Starts the service if it is not running, then asks it to draw once. */
        fun test(context: Context) {
            start(context)
            val intent = Intent(context, AyahOverlayService::class.java).apply {
                action = ACTION_SHOW_AYAH
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, AyahOverlayService::class.java))
        }
    }
}
