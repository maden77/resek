package id.garda.garda_security

import android.telecom.Call
import android.telecom.CallScreeningService

/**
 * Penyaring panggilan (CallScreeningService, API 24+).
 * Saat fitur aktif: panggilan dari nomor yang TIDAK ada di kontak ditolak
 * langsung (reject + senyap + tanpa notifikasi dering); nomor kontak dibiarkan.
 */
class CallBlockerService : CallScreeningService() {

    override fun onScreenCall(call: Call.Details) {
        val prefs = getSharedPreferences("garda_prefs", MODE_PRIVATE)
        if (!prefs.getBoolean("block_unknown_calls", false)) {
            respondAllow(call)
            return
        }
        val number = call.handle?.schemeSpecificPart?.trim().orEmpty()
        // Nomor tak terbaca (private/unknown) tetap disaring agar tidak berdering.
        if (number.length >= 4 && ContactLookup.numberInContacts(this, number)) {
            respondAllow(call)
            return
        }
        respondToCall(
            call,
            CallResponse.Builder()
                .setDisallowCall(true)
                .setRejectCall(true)
                .setSilenceCall(true)
                .setSkipNotification(true)
                .setSkipCallLog(false)
                .build(),
        )
        BlockEvents.add(
            this,
            "call",
            number.ifBlank { "Nomor privat/terbatas" },
            "Panggilan dari nomor tidak terdaftar di kontak",
        )
        BlockEvents.notify(this, "Panggilan diblokir", number.ifBlank { "Nomor privat/terbatas" })
    }

    private fun respondAllow(call: Call.Details) {
        respondToCall(call, CallResponse.Builder().build())
    }
}
