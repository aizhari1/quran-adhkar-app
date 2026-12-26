package com.example.quran_adhkar_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * The overlay service does not survive a reboot on its own, so the only way the
 * ayah keeps appearing after a restart is to start it again here — and only
 * when the user left it switched on.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == AyahOverlayService.ACTION_KEEP_ALIVE) {
            startCard(context)
            return
        }
        if (intent.action !in setOf(Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED,
                "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED",
                Intent.ACTION_TIMEZONE_CHANGED, Intent.ACTION_TIME_CHANGED)) return
        // The card comes first: nothing below may keep it from coming back.
        // An update kills the service too, not only a reboot.
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) startCard(context)
        AdhanService.refresh(context)
        // A filter the user switched on has to come back after a restart,
        // otherwise the phone is unfiltered until they open the app again.
        if (ContentFilterService.isEnabled(context)) {
            try {
                ContentFilterService.start(context)
            } catch (_: Exception) {
            }
        }
        PrayerReminderReceiver.refresh(context)
        PrayerTimesWidgetProvider.refreshAll(context)
    }

    /** Only when the user left the card switched on. */
    private fun startCard(context: Context) {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        if (!prefs.getBoolean("flutter.ayah_overlay_on", false)) return
        // Set first: if the start is refused now, the next check tries again.
        AyahOverlayService.keepAlive(context)
        try {
            AyahOverlayService.start(context)
        } catch (_: Exception) {
        }
    }
}
