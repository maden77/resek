package id.garda.garda_security

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject

/// Log lokal panggilan/SMS yang diblokir + notifikasi ringan.
object BlockEvents {
    private const val PREF = "garda_prefs"
    private const val KEY = "block_log"
    private const val CHANNEL = "garda_realtime"

    fun add(context: Context, type: String, number: String, reason: String) {
        val prefs = context.getSharedPreferences(PREF, Context.MODE_PRIVATE)
        val arr = JSONArray(prefs.getString(KEY, "[]") ?: "[]")
        val o = JSONObject()
        o.put("type", type)
        o.put("number", number)
        o.put("reason", reason)
        o.put("at", System.currentTimeMillis())
        arr.put(o)
        while (arr.length() > 50) arr.remove(0)
        prefs.edit().putString(KEY, arr.toString()).apply()
    }

    fun list(context: Context): List<Map<String, Any?>> {
        val arr = JSONArray(
            context.getSharedPreferences(PREF, Context.MODE_PRIVATE).getString(KEY, "[]") ?: "[]",
        )
        val out = mutableListOf<Map<String, Any?>>()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            out.add(
                mapOf(
                    "type" to o.optString("type"),
                    "number" to o.optString("number"),
                    "reason" to o.optString("reason"),
                    "at" to o.optLong("at"),
                ),
            )
        }
        return out
    }

    fun clear(context: Context) {
        context.getSharedPreferences(PREF, Context.MODE_PRIVATE)
            .edit().putString(KEY, "[]").apply()
    }

    fun notify(context: Context, title: String, text: String) {
        val nm = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            val ch = NotificationChannel(CHANNEL, "Proteksi Real-time", NotificationManager.IMPORTANCE_LOW)
            nm.createNotificationChannel(ch)
        }
        val n = NotificationCompat.Builder(context, CHANNEL)
            .setContentTitle(title)
            .setContentText(text)
            .setSmallIcon(android.R.drawable.stat_notify_missed_call)
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
        nm.notify(text.hashCode(), n)
    }
}
