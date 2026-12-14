package com.example.quran_adhkar_app

import android.app.Activity
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import android.widget.TextView

/** The prayer alarm's own screen. It never starts audio by itself. */
class AdhanScreenActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON)
        }
        window.statusBarColor = 0xff101f20.toInt()
        window.navigationBarColor = 0xff101f20.toInt()
        setContentView(R.layout.adhan_screen)
        render(intent)
        findViewById<TextView>(R.id.stop_adhan_screen).setOnClickListener {
            AdhanService.stop(this)
            finish()
        }
        findViewById<TextView>(R.id.dismiss_adhan_screen).setOnClickListener { finish() }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        render(intent)
    }

    private fun render(intent: Intent) {
        val at = intent.getLongExtra("at", 0).takeIf { it > 0 } ?: System.currentTimeMillis()
        val test = intent.getStringExtra("label") == "تجربة"
        val label = intent.getStringExtra("label") ?: "الصلاة"
        findViewById<TextView>(R.id.adhan_screen_prayer).text =
            if (test) "تجربة الأذان" else "صلاة $label"
        findViewById<TextView>(R.id.adhan_screen_time).text = PrayerSchedule.timeLabel(at)
    }
}
