package id.garda.garda_security

import android.content.Context
import android.net.Uri
import android.provider.ContactsContract
import android.telephony.PhoneNumberUtils

/// Pencarian nomor pada buku kontak pengguna (butuh READ_CONTACTS).
object ContactLookup {

    fun numberInContacts(context: Context, raw: String?): Boolean {
        val normalized = PhoneNumberUtils.normalizeNumber(raw ?: "") ?: ""
        if (normalized.length < 5) return false
        return runCatching {
            val uri = Uri.withAppendedPath(
                ContactsContract.PhoneLookup.CONTENT_FILTER_URI,
                Uri.encode(normalized),
            )
            context.contentResolver.query(
                uri,
                arrayOf(ContactsContract.PhoneLookup.NUMBER),
                null,
                null,
                null,
            )?.use { cursor -> cursor.moveToFirst() } == true
        }.getOrDefault(false)
    }
}
