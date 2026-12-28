package com.example.quran_adhkar_app

import android.app.AlarmManager
import android.app.KeyguardManager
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
import android.widget.ScrollView
import android.widget.TextView
import android.widget.FrameLayout
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * The ayah at unlock. A foreground service is the only way to hear the unlock
 * while the app is closed on modern Android, so it carries a quiet ongoing
 * notification and does nothing else until the phone is unlocked.
 */
class AyahOverlayService : Service() {

    private var overlay: View? = null
    private var loading = false
    private val main = Handler(Looper.getMainLooper())
    private var unlocked = false

    private val unlockReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                Intent.ACTION_USER_PRESENT -> {
                    stamp("flutter.overlay_unlock")
                    showAyah()
                }
                // No «user present» is sent when there is no lock to dismiss:
                // a phone without one, or woken inside the lock's grace time.
                Intent.ACTION_SCREEN_ON -> {
                    val keyguard = getSystemService(KEYGUARD_SERVICE) as KeyguardManager
                    if (!keyguard.isKeyguardLocked) {
                        stamp("flutter.overlay_unlock")
                        showAyah()
                    }
                }
                // A card left over from before the screen went off would block
                // the next unlock's card, so it goes with the screen.
                Intent.ACTION_SCREEN_OFF -> hideAyah()
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        startForeground(NOTIFICATION_ID, buildNotification())
        stamp("flutter.overlay_alive")
        scheduleAdhanAlarms()
        val filter = IntentFilter(Intent.ACTION_USER_PRESENT).apply {
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_SCREEN_ON)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(unlockReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(unlockReceiver, filter)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Every startForegroundService expects this, running already or not.
        startForeground(NOTIFICATION_ID, buildNotification())
        if (intent?.action != ACTION_STOP) keepAlive(this)
        when (intent?.action) {
            ACTION_STOP -> {
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_SHOW_AYAH -> {
                // «جرّب دلوقتي»: draw the same card the unlock draws, right
                // now, so the grants can be checked without locking the phone.
                // It does not spend the day's آية اليوم, which the next real
                // unlock still shows.
                showAyah(remember = false)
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

    /** Swiping the app away from recents takes the service with it on some
     *  phones, so the next check is brought forward. */
    override fun onTaskRemoved(rootIntent: Intent?) {
        keepAlive(this, 2_000L)
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        try {
            unregisterReceiver(unlockReceiver)
        } catch (_: Exception) {
        }
        hideAyah()
        super.onDestroy()
    }

    // ------------------------------------------------------------------ card

    private val prefs by lazy {
        getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
    }

    /// What happened last, for the settings page to show: an overlay that fails
    /// does so without a sound, and nothing else says why.
    private fun stamp(key: String) =
        prefs.edit().putLong(key, System.currentTimeMillis()).apply()

    private fun note(problem: String) =
        prefs.edit().putString("flutter.overlay_error", problem).apply()

    /// Where the reader is in the mushaf: an index into all 6236 ayat.
    private var position: Int
        get() = prefs.getInt(KEY_POSITION, 0)
        set(value) = prefs.edit().putInt(KEY_POSITION, value).apply()

    private var currentRoute: String? = null
    private var listenButton: TextView? = null
    private var playing = false

    private fun showAyah(remember: Boolean = true) {
        if (!Settings.canDrawOverlays(this)) {
            note("تصريح «الرسم فوق التطبيقات» مقفول")
            return
        }
        if (overlay != null || loading) return
        // Never cover a call that is ringing or in progress.
        val audio = getSystemService(AUDIO_SERVICE) as AudioManager
        if (audio.mode != AudioManager.MODE_NORMAL) return
        loading = true
        Thread {
            val ayat = try {
                QuranData.load(applicationContext)
            } catch (e: Exception) {
                android.util.Log.e("AthkarOverlay", "quran load failed", e)
                note("تعذّر قراءة المصحف: ${e.javaClass.simpleName}")
                null
            }
            main.post {
                loading = false
                if (ayat != null && overlay == null) {
                    // The first unlock of a day brings آية اليوم; after that
                    // the card goes back to where the reader is in the mushaf.
                    val daily = prefs.getString(KEY_DAILY_DAY, null) != today()
                    drawAyah(ayat, daily, remember)
                }
            }
        }.start()
    }

    private fun today() = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

    /** The ayah of the day, at the index the app's Home card uses, so the two
     *  show the same ayah. Days are counted on the UTC calendar date: counted
     *  in local time the index moves with the clock change twice a year. */
    private fun dailyIndex(size: Int): Int {
        val now = Calendar.getInstance()
        val utc = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
            clear()
            set(now.get(Calendar.YEAR), now.get(Calendar.MONTH), now.get(Calendar.DAY_OF_MONTH))
        }
        val days = ((utc.timeInMillis - EPOCH_2000) / DAY_MS).toInt()
        return Math.floorMod(days, size)
    }

    private fun drawAyah(
        ayat: List<QuranData.Ayah>,
        daily: Boolean = false,
        remember: Boolean = true,
        peek: Int? = null,
    ) {
        val index = peek
            ?: if (daily) dailyIndex(ayat.size) else Math.floorMod(position, ayat.size)
        // Turning pages from آية اليوم only looks around: it does not move the
        // reader's own place in the mushaf.
        val browsing = daily || peek != null
        val ayah = ayat[index]
        currentRoute = "/ayah?surah=${ayah.surah}&ayah=${ayah.number}"
        if (daily && remember) prefs.edit().putString(KEY_DAILY_DAY, today()).apply()

        val card = newCard()

        // Top: what you did with it on one side, help with it on the other.
        val top = row()
        top.addView(button("قريتها", filled = true) {
            markRead(ayah)
            if (!browsing) position = (index + 1) % ayat.size
            hideAyah()
        })
        top.addView(button("بعدين") { hideAyah() })
        top.addView(View(this), LinearLayout.LayoutParams(0, 1, 1f))
        val tafsirToggle = button("التفسير") {}
        val listen = button("استمع") { toggleListen(ayah) }
        listenButton = listen
        top.addView(tafsirToggle)
        top.addView(listen)
        card.addView(top)
        card.addView(rule())

        val body = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val quran = font("UthmanicHafs.ttf")
        if (daily) body.addView(label("آية اليوم", 12f, GOLD, font("IBMPlexSansArabic-Medium.ttf")))
        if (ayah.number == 1 && ayah.surah != 1 && ayah.surah != 9) {
            body.addView(label(ayat[0].text, 20f, INK, quran))
        }
        body.addView(label(ayah.text, 24f, INK, quran).apply { setLineSpacing(dp(6).toFloat(), 1f) })
        body.addView(label(
            "${ayah.surahName} ${arabic(ayah.number)} · الجزء ${arabic(ayah.juz)}",
            13f, GOLD, font("IBMPlexSansArabic-Medium.ttf")))
        val tafsir = label(QuranData.tafsirOf(ayah), 15f, GREEN, font("IBMPlexSansArabic-Regular.ttf")).apply {
            setLineSpacing(dp(5).toFloat(), 1f)
            visibility = if (prefs.getBoolean(KEY_TAFSIR, true)) View.VISIBLE else View.GONE
        }
        body.addView(tafsir)
        tafsirToggle.setOnClickListener {
            val show = tafsir.visibility != View.VISIBLE
            tafsir.visibility = if (show) View.VISIBLE else View.GONE
            prefs.edit().putBoolean(KEY_TAFSIR, show).apply()
        }
        // Long ayat scroll inside the card; the buttons stay where they are.
        val scroll = ScrollView(this).apply { addView(body) }
        card.addView(scroll, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
        card.addView(rule())

        val bottom = row()
        bottom.addView(button("السابقة") { move(ayat, index, -1, browsing) })
        bottom.addView(View(this), LinearLayout.LayoutParams(0, 1, 1f))
        bottom.addView(button("مشاركة") { share(ayah) })
        bottom.addView(button("افتحها") { openApp() })
        bottom.addView(View(this), LinearLayout.LayoutParams(0, 1, 1f))
        bottom.addView(button("التالية") { move(ayat, index, 1, browsing) })
        card.addView(bottom)

        attach(card)
    }

    /** The adhkar reminder keeps a short card of its own. It takes the screen
     *  from the ayah card: it is the one card that is due at a moment. */
    private fun showCard(body: String, reference: String) {
        if (!Settings.canDrawOverlays(this)) return
        hideAyah()
        currentRoute = null
        val card = newCard()
        card.addView(label(body, 20f, INK, font("IBMPlexSansArabic-SemiBold.ttf")))
        card.addView(label(reference, 14f, GREEN, font("IBMPlexSansArabic-Regular.ttf")))
        card.addView(button("تمام", filled = true) { hideAyah() })
        attach(card)
    }

    private fun move(ayat: List<QuranData.Ayah>, from: Int, delta: Int, browsing: Boolean) {
        val next = Math.floorMod(from + delta, ayat.size)
        if (!browsing) position = next
        hideAyah()
        drawAyah(ayat, peek = if (browsing) next else null)
    }

    private fun markRead(ayah: QuranData.Ayah) {
        val now = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssXXX", Locale.US).format(Date())
        prefs.edit().putString("flutter.ayah_read_${ayah.key}", now).apply()
    }

    /// Listening opens the ayah in the app and plays it there, with the reciter
    /// the reader chose. The card itself does not stream: a reciter hardcoded
    /// into the overlay would ignore his choice, and the app already knows how
    /// to play the one he picked.
    private fun toggleListen(ayah: QuranData.Ayah) {
        if (playing) {
            stopListening()
            return
        }
        hideAyah()
        try {
            startActivity(Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("route", "/ayah?surah=${ayah.surah}&ayah=${ayah.number}&play=1")
            })
        } catch (_: Exception) {
        }
    }

    private fun stopListening() {
        if (!playing) return
        playing = false
        listenButton?.text = "استمع"
        AyahAudioService.stop(this)
    }

    private fun share(ayah: QuranData.Ayah) {
        val text = "﴿${ayah.text}﴾\n[${ayah.surahName}: ${arabic(ayah.number)}]\n\n" +
            "التفسير الميسر:\n${QuranData.tafsirOf(ayah)}"
        val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        hideAyah()
        try {
            startActivity(Intent.createChooser(send, "مشاركة الآية")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (_: Exception) {
        }
    }

    private fun openApp() {
        val route = currentRoute
        hideAyah()
        try {
            startActivity(Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                if (route != null) putExtra("route", route)
            })
        } catch (_: Exception) {
        }
    }

    // ----------------------------------------------------------------- views

    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()

    private fun arabic(n: Int) =
        n.toString().map { '٠' + (it - '0') }.joinToString("")

    private fun font(name: String): Typeface = try {
        Typeface.createFromAsset(assets, "flutter_assets/assets/fonts/$name")
    } catch (_: Exception) {
        Typeface.DEFAULT
    }

    private fun shape(fill: Int, radius: Int) = GradientDrawable().apply {
        cornerRadius = dp(radius).toFloat()
        setColor(fill)
    }

    private fun newCard() = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        layoutDirection = View.LAYOUT_DIRECTION_RTL
        setPadding(dp(14), dp(12), dp(14), dp(10))
        background = shape(PAPER, 14)
        // Swallows taps, so only the dimmed area around the card dismisses it.
        isClickable = true
    }

    private fun row() = LinearLayout(this).apply {
        orientation = LinearLayout.HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
    }

    private fun rule() = View(this).apply {
        setBackgroundColor(Color.parseColor("#40A8842C"))
        layoutParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, dp(1)
        ).apply { setMargins(0, dp(8), 0, dp(8)) }
    }

    private fun label(value: String, size: Float, color: Int, face: Typeface) =
        TextView(this).apply {
            text = value
            textSize = size
            setTextColor(color)
            typeface = face
            gravity = Gravity.CENTER
            setPadding(dp(4), dp(6), dp(4), dp(6))
        }

    private fun button(value: String, filled: Boolean = false, onTap: () -> Unit) =
        TextView(this).apply {
            text = value
            textSize = 13f
            typeface = font("IBMPlexSansArabic-Medium.ttf")
            setTextColor(if (filled) PAPER else INK)
            gravity = Gravity.CENTER
            minHeight = dp(40)
            setPadding(dp(10), dp(4), dp(10), dp(4))
            if (filled) background = shape(INK, 8)
            setOnClickListener { onTap() }
        }

    private fun attach(card: View) {
        // A card over the screen, not a page on it: no scrim, and the window is
        // only as big as the card, so the apps behind it stay visible.
        val root = FrameLayout(this).apply {
            setBackgroundColor(Color.TRANSPARENT)
            setPadding(dp(18), dp(56), dp(18), dp(56))
            addView(card, FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.CENTER))
            setOnClickListener { hideAyah() }
        }
        @Suppress("DEPRECATION")
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        else WindowManager.LayoutParams.TYPE_SYSTEM_ALERT
        val width = (resources.displayMetrics.widthPixels * 0.92f).toInt()
        val params = WindowManager.LayoutParams(
            width,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        )
        params.gravity = Gravity.CENTER
        root.setOnTouchListener { _, event ->
            if (event.action == android.view.MotionEvent.ACTION_OUTSIDE) {
                hideAyah()
                true
            } else false
        }
        try {
            (getSystemService(WINDOW_SERVICE) as WindowManager).addView(root, params)
            overlay = root
            stamp("flutter.overlay_shown")
            prefs.edit().remove("flutter.overlay_error").apply()
            // Nothing traps him: it goes on its own too.
            main.removeCallbacksAndMessages(null)
            main.postDelayed({ hideAyah() }, 45_000)
        } catch (e: Exception) {
            overlay = null
            note("الموبايل رفض عرض الكارت: ${e.javaClass.simpleName}")
        }
    }

    private fun hideAyah() {
        stopListening()
        listenButton = null
        val view = overlay ?: return
        try {
            (getSystemService(WINDOW_SERVICE) as WindowManager).removeView(view)
        } catch (_: Exception) {
        }
        overlay = null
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
            // Started as a foreground service, so the reminder still arrives
            // when the system has killed the service in the meantime.
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val pending = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                PendingIntent.getForegroundService(this, id, intent, flags)
            else PendingIntent.getService(this, id, intent, flags)
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, best, pending)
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
        private const val KEY_POSITION = "flutter.unlock_ayah_position"
        private const val KEY_DAILY_DAY = "flutter.unlock_ayah_daily_day"
        private const val EPOCH_2000 = 946_684_800_000L
        private const val DAY_MS = 86_400_000L
        private const val KEY_TAFSIR = "flutter.unlock_ayah_tafsir"
        private val PAPER = Color.parseColor("#F7F4EC")
        private val INK = Color.parseColor("#0F2C24")
        private val GREEN = Color.parseColor("#2E5E3E")
        private val GOLD = Color.parseColor("#8A6A1F")
        private const val KEEP_ALIVE_ID = 4212
        private const val KEEP_ALIVE_MS = 10 * 60_000L
        const val ACTION_KEEP_ALIVE = "com.example.quran_adhkar_app.KEEP_AYAH_OVERLAY"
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

        /**
         * ColorOS and others kill the service without restarting it, and an
         * unlock alone does not start an app that is not running. This alarm
         * brings it back. It does not wake the phone: it is delivered when the
         * phone is next awake, so it costs nothing while the screen is off.
         */
        fun keepAlive(context: Context, delay: Long = KEEP_ALIVE_MS) {
            val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pending = PendingIntent.getBroadcast(
                context,
                KEEP_ALIVE_ID,
                Intent(context, BootReceiver::class.java).setAction(ACTION_KEEP_ALIVE),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val at = SystemClock.elapsedRealtime() + delay
            // Only an exact alarm may start a foreground service from the
            // background on Android 12 and later.
            val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                manager.canScheduleExactAlarms()
            if (exact) manager.setExact(AlarmManager.ELAPSED_REALTIME, at, pending)
            else manager.set(AlarmManager.ELAPSED_REALTIME, at, pending)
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
