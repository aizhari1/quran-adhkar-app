package com.example.quran_adhkar_app

import android.app.Activity
import android.app.AlarmManager
import android.media.AudioManager
import android.content.Intent
import android.net.Uri
import android.net.VpnService
import android.media.projection.MediaProjectionManager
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

    companion object {
        private const val VPN_REQUEST = 0x0C0F
        private const val CAPTURE_REQUEST = 0x0C10
    }
    /** Asks the launcher to place one of our widgets; false when it cannot. */
    private fun pinWidget(name: String?): Boolean {
        val provider = when (name) {
            "DhikrRingWidgetProvider" -> DhikrRingWidgetProvider::class.java
            "DhikrWidgetProvider" -> DhikrWidgetProvider::class.java
            "AyahWidgetProvider" -> AyahWidgetProvider::class.java
            "PrayerTimesWidgetProvider" -> PrayerTimesWidgetProvider::class.java
            "ArcWidgetProvider" -> ArcWidgetProvider::class.java
            "DayWidgetProvider" -> DayWidgetProvider::class.java
            "WirdWidgetProvider" -> WirdWidgetProvider::class.java
            else -> return false
        }
        val manager = android.appwidget.AppWidgetManager.getInstance(this)
        if (!manager.isRequestPinAppWidgetSupported) return false
        return try {
            manager.requestPinAppWidget(
                android.content.ComponentName(this, provider), null, null)
        } catch (_: Exception) {
            false
        }
    }

    // The widget reads the same storage the app writes, so it is refreshed
    // whenever the user leaves the app: the card is never a day behind.
    override fun onStop() {
        super.onStop()
        WidgetRefresh.all(this)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WidgetRefresh.all(this)
        // Alarms die with a reboot, and the adhan has to survive one, so the
        // service is asked to re-schedule every time the app is opened.
        AdhanService.refresh(this)
        // The system may have killed the unlock card's service; bring it back.
        // Guarded: nothing added to the launch path may take the app down.
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
            if (prefs.getBoolean("flutter.ayah_overlay_on", false)) {
                AyahOverlayService.start(this)
            }
        } catch (t: Throwable) {
            android.util.Log.w("AthkarAlarms", "overlay start at launch failed", t)
        }
        // The reminders before each prayer are their own alarms. A launch must
        // never die because of them: whatever goes wrong here is logged and the
        // app opens anyway.
        try {
            PrayerReminderReceiver.refresh(this)
        } catch (t: Throwable) {
            android.util.Log.w("AthkarAlarms", "reminder refresh at launch failed", t)
        }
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

    /// The consent dialog is a system screen, so the answer arrives here.
    private var vpnResult: MethodChannel.Result? = null
    private var captureResult: MethodChannel.Result? = null

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == CAPTURE_REQUEST) {
            captureResult?.success(resultCode == Activity.RESULT_OK)
            captureResult = null
            return
        }
        if (requestCode == VPN_REQUEST) {
            vpnResult?.success(resultCode == Activity.RESULT_OK)
            vpnResult = null
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        // The device-wide DNS filter: status, the one-time VPN consent, and the
        // switch. The screen that drives it is honest about what it covers, so
        // the channel reports the service's real state and nothing else.
        // The browsing cover: groundwork only. Nothing in the app turns it on
        // yet; the preview screen does, and the two permissions it needs are
        // explained there rather than being silently requested.
        MethodChannel(engine.dartExecutor.binaryMessenger, "athkar/screen_cover")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(ScreenCoverService.status(this))
                    "hasUsageAccess" -> result.success(ScreenCoverService.hasUsageAccess(this))
                    "hasOverlay" -> result.success(ScreenCoverService.hasOverlay(this))
                    "openUsageSettings" -> {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(null)
                    }
                    "openOverlaySettings" -> {
                        startActivity(
                            Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName"),
                            )
                        )
                        result.success(null)
                    }
                    "start" -> {
                        ScreenCoverService.start(this)
                        result.success(ScreenCoverService.status(this))
                    }
                    "stop" -> {
                        ScreenCoverService.stop(this)
                        result.success(ScreenCoverService.status(this))
                    }
                    // The capture consent a region-blur mode would need. Asked
                    // for here so the permission flow exists and can be
                    // measured; nothing captures frames yet.
                    "requestCapture" -> {
                        val manager = getSystemService(MediaProjectionManager::class.java)
                        captureResult = result
                        startActivityForResult(manager.createScreenCaptureIntent(), CAPTURE_REQUEST)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(engine.dartExecutor.binaryMessenger, "athkar/content_filter")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(ContentFilterService.status(this))
                    "hasPermission" -> result.success(VpnService.prepare(this) == null)
                    "requestPermission" -> {
                        val intent = VpnService.prepare(this)
                        if (intent == null) {
                            result.success(true)
                        } else {
                            vpnResult = result
                            startActivityForResult(intent, VPN_REQUEST)
                        }
                    }
                    "start" -> {
                        ContentFilterService.start(this)
                        result.success(ContentFilterService.status(this))
                    }
                    "stop" -> {
                        ContentFilterService.stop(this)
                        result.success(ContentFilterService.status(this))
                    }
                    else -> result.notImplemented()
                }
            }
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
        // one country, so it stays right if the user travels. Android ships the World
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
        TajweedChannel.register(this, engine.dartExecutor.binaryMessenger)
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
                        DhikrRingWidgetProvider.refreshAll(this)
                        result.success(null)
                    }
                    "pin" -> result.success(pinWidget(call.argument<String>("name")))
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
                    // ColorOS has no public API for auto-start; the only way in
                    // is the settings activity its own manager exposes, and the
                    // component name differs between ColorOS versions. Each is
                    // tried in turn and the answer says whether one opened, so
                    // the screen can fall back to written steps.
                    "openAutoStart" -> {
                        val candidates = listOf(
                            "com.coloros.safecenter" to
                                "com.coloros.safecenter.permission.startup.StartupAppListActivity",
                            "com.coloros.safecenter" to
                                "com.coloros.safecenter.startupapp.StartupAppListActivity",
                            "com.oppo.safe" to
                                "com.oppo.safe.permission.startup.StartupAppListActivity",
                            "com.coloros.oppoguardelf" to
                                "com.coloros.powermanager.fuelgaue.PowerUsageModelActivity",
                            "com.coloros.oppoguardelf" to
                                "com.coloros.oppoguardelf.StartupAppListActivity",
                        )
                        var opened = false
                        for ((pkg, cls) in candidates) {
                            val intent = Intent().apply {
                                component = android.content.ComponentName(pkg, cls)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            try {
                                startActivity(intent)
                                opened = true
                                break
                            } catch (_: Exception) {
                            }
                        }
                        if (!opened) {
                            try {
                                startActivity(
                                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                        Uri.parse("package:$packageName"))
                                )
                                opened = true
                            } catch (_: Exception) {
                            }
                        }
                        result.success(opened)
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
                    "openNotificationSettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            })
                        } catch (_: Exception) { }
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
