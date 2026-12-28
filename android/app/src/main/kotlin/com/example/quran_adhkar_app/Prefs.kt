package com.example.quran_adhkar_app

import android.content.SharedPreferences

/**
 * A whole number from the store the app and the native side share.
 *
 * Flutter writes every int as a Long, and `getInt` on a Long throws. That took
 * down each widget and receiver that read a number the app had written.
 */
fun SharedPreferences.number(key: String, fallback: Int): Int =
    (all[key] as? Number)?.toInt() ?: fallback
