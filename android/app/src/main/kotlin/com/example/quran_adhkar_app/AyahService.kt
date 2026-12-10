package com.example.quran_adhkar_app

import android.app.*
import android.content.*
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.*
import android.widget.*
import org.json.JSONArray

/** Shows the next ayah of the khatma each time the phone is unlocked. */
class AyahService : Service() {
    private var card: View? = null
    private val ayahs by lazy {
        val pages = JSONArray(assets.open("flutter_assets/assets/quran/quran.json")
            .bufferedReader().use { it.readText() })
        val list = ArrayList<JSONArray>(6236)
        for (i in 0 until pages.length()) {
            val p = pages.getJSONArray(i)
            for (j in 0 until p.length()) list.add(p.getJSONArray(j))
        }
        list
    }
    private val unlock = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) {
            if (i.action == Intent.ACTION_SCREEN_OFF) hide() else show()
        }
    }

    override fun onBind(i: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        val nm = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) nm.createNotificationChannel(
            NotificationChannel("ayah", "آية الختمة", NotificationManager.IMPORTANCE_MIN))
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "ayah")
            else Notification.Builder(this)
        val n = b.setSmallIcon(R.drawable.ic_stat).setContentTitle("ختمة الآيات مفعّلة").build()
        if (Build.VERSION.SDK_INT >= 34)
            startForeground(7, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        else startForeground(7, n)
        registerReceiver(unlock, IntentFilter().apply {
            addAction(Intent.ACTION_USER_PRESENT)
            addAction(Intent.ACTION_SCREEN_OFF)
        })
    }

    override fun onStartCommand(i: Intent?, f: Int, id: Int) = START_STICKY

    override fun onDestroy() {
        hide()
        unregisterReceiver(unlock)
        super.onDestroy()
    }

    private fun hide() {
        card?.let { getSystemService(WindowManager::class.java).removeView(it) }
        card = null
    }

    private fun text(s: String, size: Float, color: String) = TextView(this).apply {
        text = s
        textSize = size
        gravity = Gravity.CENTER
        setTextColor(Color.parseColor(color))
        setPadding(0, 12, 0, 12)
    }

    private fun show() {
        if (card != null || !Settings.canDrawOverlays(this)) return
        val p = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
        val index = p.getLong("flutter.ayah_index", 0).toInt()
        if (index >= ayahs.size) return
        val a = ayahs[index]
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(48, 36, 48, 36)
            background = GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.parseColor("#F714473A"), Color.parseColor("#F707131C"))
            ).apply {
                cornerRadius = 60f
                setStroke(4, Color.parseColor("#C5A46D"))
            }
        }
        box.addView(text("آية ${index + 1} من ${ayahs.size}", 13f, "#D4BC8E"))
        val body = text(a.getString(2), 26f, "#F7F4EC").apply {
            typeface = Typeface.createFromAsset(assets,
                "flutter_assets/assets/fonts/ScheherazadeNew-Regular.ttf")
        }
        val scroll = ScrollView(this).apply { addView(body) }
        box.addView(scroll, LinearLayout.LayoutParams(-1, 0, 1f))
        val name = (p.getString("flutter.ayah_surahs", "") ?: "").split(",")
            .getOrNull(a.getInt(0) - 1) ?: ""
        box.addView(text("سورة $name • آية ${a.getInt(1)}", 13f, "#B9C9C1"))
        box.addView(text("✓  قرأتها", 22f, "#E3CC98").apply {
            setOnClickListener {
                p.edit().putLong("flutter.ayah_index", index + 1L).apply()
                hide()
                if (index + 1 == ayahs.size) Toast.makeText(this@AyahService,
                    "تمت الختمة، تقبل الله", Toast.LENGTH_LONG).show()
            }
        })
        if (index > 0) box.addView(text("الآية السابقة", 14f, "#93A89F").apply {
            setOnClickListener {
                p.edit().putLong("flutter.ayah_index", index - 1L).apply()
                hide()
                show()
            }
        })
        box.addView(text("لاحقًا", 14f, "#93A89F").apply { setOnClickListener { hide() } })
        val type = if (Build.VERSION.SDK_INT >= 26)
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else WindowManager.LayoutParams.TYPE_PHONE
        val m = resources.displayMetrics
        getSystemService(WindowManager::class.java).addView(box, WindowManager.LayoutParams(
            (m.widthPixels * 0.9).toInt(), (m.heightPixels * 0.65).toInt(), type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE, PixelFormat.TRANSLUCENT))
        card = box
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val on = c.getSharedPreferences("ayah", Context.MODE_PRIVATE).getBoolean("on", false)
        if (!on) return
        val s = Intent(c, AyahService::class.java)
        if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(s) else c.startService(s)
    }
}
