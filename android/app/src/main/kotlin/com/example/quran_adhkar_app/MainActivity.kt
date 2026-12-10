package com.example.quran_adhkar_app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.embedding.android.FlutterActivity

class MainActivity: FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "ayah").setMethodCallHandler { call, result ->
            val s = Intent(this, AyahService::class.java)
            val store = getSharedPreferences("ayah", MODE_PRIVATE).edit()
            if (call.method == "stop") {
                stopService(s)
                store.putBoolean("on", false).apply()
                result.success(false)
            } else if (!Settings.canDrawOverlays(this)) {
                startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:$packageName")))
                result.success(false)
            } else {
                if (Build.VERSION.SDK_INT >= 26) startForegroundService(s) else startService(s)
                store.putBoolean("on", true).apply()
                result.success(true)
            }
        }
    }

    override fun onPause() {
        super.onPause()
        sendBroadcast(Intent(this, AdhkarWidget::class.java).setAction(AdhkarWidget.REFRESH))
    }
}
