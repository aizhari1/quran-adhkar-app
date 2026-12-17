package com.example.quran_adhkar_app

import android.app.AlarmManager
import android.media.AudioManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import android.hardware.GeomagneticField
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // The widget reads the same storage the app writes, so it is refreshed
    // whenever he leaves the app: the card is never a day behind.
    override fun onStop() {
        super.onStop()
        WirdWidgetProvider.refreshAll(this)
        AyahWidgetProvider.refreshAll(this)
        PrayerTimesWidgetProvider.refreshAll(this)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WirdWidgetProvider.refreshAll(this)
        AyahWidgetProvider.refreshAll(this)
        PrayerTimesWidgetProvider.refreshAll(this)
        // Alarms die with a reboot, and the adhan has to survive one, so the
        // service is asked to re-schedule every time the app is opened.
        AdhanService.refresh(this)
    }

    /// Set once Dart asks for the launch route, so a tap that arrives while the
    /// app is already running can be handed over as well.
    private var launchChannel: MethodChannel? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        routeFrom(intent)?.let { route ->
            launchChannel?.invokeMethod("navigate", route)
        }
    }

    /// The route a tap asked for. A widget or a reminder may carry it as an
    /// extra, and an alarm scheduled with a bare path URI carries it in the
    /// intent data, so both are read. Without this a prayer reminder opened the
    /// app on Home instead of the prayer screen it was about.
    private fun routeFrom(intent: Intent?): String? {
        intent ?: return null
        intent.getStringExtra("route")?.takeIf { it.isNotEmpty() }?.let { return it }
        val data = intent.data ?: return null
        if (data.scheme != null) return null
        return data.path?.takeIf { it.startsWith("/") && it.length > 1 }
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        // A widget tap carries the ayah to open. Dart asks for it at startup and
        // is told about later taps through the same channel.
        MethodChannel(engine.dartExecutor.binaryMessenger, "athkar/launch")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "initialRoute" -> {
                        launchChannel = MethodChannel(
                            engine.dartExecutor.binaryMessenger, "athkar/launch"
                        )
                        result.success(routeFrom(intent))
                        // Consume it, so a later cold start does not reopen it.
                        intent?.removeExtra("route")
                        intent?.data = null
                    }
                    else -> result.notImplemented()
                }
            }
        // The magnetometer reads magnetic north; the qibla bearing is a true
        // bearing. The gap is the declination, and it has to come from a real
        // magnetic model at the coordinate in question, not a fixed number for
        // one country, so it stays right if he travels. Android ships the World
        // Magnetic Model behind GeomagneticField.
        MethodChannel(engine.dartExecutor.binaryMessenger, "athkar/geomag")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "declination" -> {
                        val lat = call.argument<Double>("lat")
                        val lng = call.argument<Double>("lng")
                        if (lat == null || lng == null) {
                            result.error("bad_args", "lat/lng required", null)
                        } else {
                            val field = GeomagneticField(
                                lat.toFloat(),
                                lng.toFloat(),
                                0f,
                                System.currentTimeMillis()
                            )
                            result.success(field.declination.toDouble())
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        // The qibla screen needs the live magnetometer, not a one-off reading.
        EventChannel(engine.dartExecutor.binaryMessenger, "athkar/compass")
            .setStreamHandler(CompassChannel(this))
        // The ayah card on the home screen is drawn by Android; this lets the
        // app hand it an ayah and ask for a redraw.
        MethodChannel(engine.dartExecutor.binaryMessenger, "athkar/ayah_widget")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "refresh" -> {
                        AyahWidgetProvider.refreshAll(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        // The dhikr counter also lives on the home screen; keep the two in step.
        MethodChannel(engine.dartExecutor.binaryMessenger, "athkar/dhikr_widget")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "refresh" -> {
                        DhikrWidgetProvider.refreshAll(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(engine.dartExecutor.binaryMessenger, "athkar/overlay")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canDrawOverlays" -> result.success(Settings.canDrawOverlays(this))
                    "requestOverlay" -> {
                        startActivity(
                            Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            )
                        )
                        result.success(null)
                    }
                    "ignoringBattery" -> {
                        val pm = getSystemService(POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    }
                    "requestBattery" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            startActivity(
                                Intent(
                                    Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                    Uri.parse("package:$packageName")
                                )
                            )
                        }
                        result.success(null)
                    }
                    "canExactAlarms" -> {
                        val am = getSystemService(ALARM_SERVICE) as AlarmManager
                        result.success(
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
                                am.canScheduleExactAlarms() else true
                        )
                    }
                    "requestExactAlarms" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            startActivity(
                                Intent(
                                    Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                                    Uri.parse("package:$packageName")
                                )
                            )
                        }
                        result.success(null)
                    }
                    "canFullScreenAdhan" -> {
                        val notification = getSystemService(android.app.NotificationManager::class.java)
                        result.success(Build.VERSION.SDK_INT < 34 || notification.canUseFullScreenIntent())
                    }
                    "allowFullScreenAdhan" -> {
                        if (Build.VERSION.SDK_INT >= 34) startActivity(Intent(
                            Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:$packageName")))
                        result.success(null)
                    }
                    "refreshPrayerSchedule" -> {
                        AdhanService.refresh(this)
                        PrayerReminderReceiver.refresh(this)
                        PrayerTimesWidgetProvider.refreshAll(this)
                        result.success(null)
                    }
                    "refreshAdhan" -> {
                        PrayerReminderReceiver.refresh(this)
                        PrayerTimesWidgetProvider.refreshAll(this)
                        AdhanService.refresh(this)
                        result.success(null)
                    }
                    "testAdhan" -> {
                        val url = call.argument<String>("url") ?: ""
                        val label = call.argument<String>("label") ?: "تجربة"
                        val audio = getSystemService(AUDIO_SERVICE) as AudioManager
                        when {
                            url.isEmpty() -> result.success("no-url")
                            // The service refuses to play on silent or vibrate, so
                            // the test says that instead of doing nothing.
                            audio.ringerMode != AudioManager.RINGER_MODE_NORMAL ->
                                result.success("silent")
                            else -> {
                                AdhanService.playNow(this, url, label)
                                result.success("started")
                            }
                        }
                    }
                    "testAdhan" -> {
                        val url = call.argument<String>("url") ?: ""
                        val label = call.argument<String>("label") ?: "تجربة"
                        val audio = getSystemService(AUDIO_SERVICE) as AudioManager
                        when {
                            url.isEmpty() -> result.success("no-url")
                            // The service refuses to play on silent or vibrate, so
                            // the test says that instead of doing nothing.
                            audio.ringerMode != AudioManager.RINGER_MODE_NORMAL ->
                                result.success("silent")
                            else -> {
                                AdhanService.playNow(this, url, label)
                                result.success("started")
                            }
                        }
                    }
                    "stopAdhan" -> {
                        AdhanService.stop(this)
                        result.success(null)
                    }
                    "notificationsAllowed" -> {
                        result.success(
                            androidx.core.app.NotificationManagerCompat
                                .from(this).areNotificationsEnabled()
                        )
                    }
                    "notificationsAllowed" -> {
                        result.success(
                            androidx.core.app.NotificationManagerCompat
                                .from(this).areNotificationsEnabled()
                        )
                    }
                    "testOverlay" -> {
                        AyahOverlayService.test(this)
                        result.success(null)
                    }
                    "setEnabled" -> {
                        val on = call.argument<Boolean>("on") ?: false
                        if (on) AyahOverlayService.start(this) else AyahOverlayService.stop(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
