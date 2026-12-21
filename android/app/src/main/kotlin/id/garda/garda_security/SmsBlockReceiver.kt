package id.garda.garda_security

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.Telephony

/**
 * Deteksi SMS masuk dari nomor yang tidak ada di kontak.
 * Catatan platform: penghentian (penghapusan) SMS penuh hanya berlaku saat
 * aplikasi menjadi aplikasi SMS default. Untuk aplikasi biasa receiver ini
 * mencatat kejadian dan menampilkan peringatan; flag abortBroadcast dipanggil
 * sebagai upaya terbaik pada perangkat yang mengizinkan.
 */
class SmsBlockReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val prefs = context.getSharedPreferences("garda_prefs", Context.MODE_PRIVATE)
        if (!prefs.getBoolean("block_unknown_sms", false)) return
        if (context.checkSelfPermission(Manifest.permission.READ_SMS) != PackageManager.PERMISSION_GRANTED) return

        val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return
        val sender = messages.firstOrNull()?.originatingAddress ?: return
        if (sender.isBlank()) return
        if (ContactLookup.numberInContacts(context, sender)) return

        runCatching { abortBroadcast() }
        BlockEvents.add(context, "sms", sender, "SMS dari nomor tidak terdaftar di kontak")
        BlockEvents.notify(context, "SMS dari nomor tak dikenal", sender)
    }
}
