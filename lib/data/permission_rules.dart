import '../models/security_models.dart';

/// Daftar izin (Android permission) yang dipetakan ke tingkat risiko.
/// Semakin berbahaya izinnya, semakin tinggi prioritas ditampilkan.
const Map<String, PermissionRule> kPermissionRules = {
  // ===== Bahaya tinggi: akses akun / pesan / rekam lokal =====
  'android.permission.READ_SMS': PermissionRule(
      permission: 'android.permission.READ_SMS',
      groupLabel: 'Baca SMS',
      severity: Severity.danger,
      reason: 'Bisa membaca kode OTP dan pesan bank — sering disalahgunakan malware.'),
  'android.permission.SEND_SMS': PermissionRule(
      permission: 'android.permission.SEND_SMS',
      groupLabel: 'Kirim SMS',
      severity: Severity.danger,
      reason: 'Bisa mengirim SMS premium berbayar tanpa izin Anda.'),
  'android.permission.RECEIVE_SMS': PermissionRule(
      permission: 'android.permission.RECEIVE_SMS',
      groupLabel: 'Terima SMS',
      severity: Severity.warning,
      reason: 'Membaca pesan masuk; sebaiknya hanya aplikasi perpesanan resmi.'),
  'android.permission.READ_CALL_LOG': PermissionRule(
      permission: 'android.permission.READ_CALL_LOG',
      groupLabel: 'Riwayat Panggilan',
      severity: Severity.warning,
      reason: 'Melihat seluruh riwayat telepon Anda.'),
  'android.permission.PROCESS_OUTGOING_CALLS': PermissionRule(
      permission: 'android.permission.PROCESS_OUTGOING_CALLS',
      groupLabel: 'Panggilan Keluar',
      severity: Severity.warning,
      reason: 'Memantau atau mengintervensi panggilan keluar.'),
  'android.permission.CALL_PHONE': PermissionRule(
      permission: 'android.permission.CALL_PHONE',
      groupLabel: 'Menelepon',
      severity: Severity.warning,
      reason: 'Menelepon tanpa konfirmasi pengguna.'),
  'android.permission.READ_CONTACTS': PermissionRule(
      permission: 'android.permission.READ_CONTACTS',
      groupLabel: 'Kontak',
      severity: Severity.warning,
      reason: 'Mengambil daftar kontak lengkap.'),
  'android.permission.WRITE_CONTACTS': PermissionRule(
      permission: 'android.permission.WRITE_CONTACTS',
      groupLabel: 'Ubah Kontak',
      severity: Severity.warning,
      reason: 'Mengubah atau menambah kontak.'),
  'android.permission.READ_PHONE_STATE': PermissionRule(
      permission: 'android.permission.READ_PHONE_STATE',
      groupLabel: 'Status Telepon',
      severity: Severity.info,
      reason: 'Membaca identitas perangkat dan status panggilan.'),

  // ===== Lokasi =====
  'android.permission.ACCESS_FINE_LOCATION': PermissionRule(
      permission: 'android.permission.ACCESS_FINE_LOCATION',
      groupLabel: 'Lokasi Akurat',
      severity: Severity.warning,
      reason: 'Melacak posisi GPS presisi tinggi, bahkan di latar belakang.'),
  'android.permission.ACCESS_COARSE_LOCATION': PermissionRule(
      permission: 'android.permission.ACCESS_COARSE_LOCATION',
      groupLabel: 'Lokasi Perkiraan',
      severity: Severity.info,
      reason: 'Perkiraan lokasi via jaringan seluler/Wi-Fi.'),
  'android.permission.ACCESS_BACKGROUND_LOCATION': PermissionRule(
      permission: 'android.permission.ACCESS_BACKGROUND_LOCATION',
      groupLabel: 'Lokasi Latar Belakang',
      severity: Severity.danger,
      reason: 'Melacak lokasi terus-menerus walau aplikasi tidak dibuka.'),

  // ===== Sensor =====
  'android.permission.CAMERA': PermissionRule(
      permission: 'android.permission.CAMERA',
      groupLabel: 'Kamera',
      severity: Severity.warning,
      reason: 'Mengakses kamera; risiko penyadapan visual jika disalahgunakan.'),
  'android.permission.RECORD_AUDIO': PermissionRule(
      permission: 'android.permission.RECORD_AUDIO',
      groupLabel: 'Mikrofon',
      severity: Severity.danger,
      reason: 'Rekaman suara; penggunaan latar belakang mencurigakan.'),
  'android.permission.BODY_SENSORS': PermissionRule(
      permission: 'android.permission.BODY_SENSORS',
      groupLabel: 'Sensor Tubuh',
      severity: Severity.info,
      reason: 'Data jam tangan/kesehatan terhubung.'),

  // ===== Penyimpanan =====
  'android.permission.READ_EXTERNAL_STORAGE': PermissionRule(
      permission: 'android.permission.READ_EXTERNAL_STORAGE',
      groupLabel: 'Baca Penyimpanan',
      severity: Severity.warning,
      reason: 'Membaca file/foto/video di penyimpanan bersama.'),
  'android.permission.WRITE_EXTERNAL_STORAGE': PermissionRule(
      permission: 'android.permission.WRITE_EXTERNAL_STORAGE',
      groupLabel: 'Tulis Penyimpanan',
      severity: Severity.warning,
      reason: 'Menulis/menghapus file di penyimpanan bersama.'),
  'android.permission.MANAGE_EXTERNAL_STORAGE': PermissionRule(
      permission: 'android.permission.MANAGE_EXTERNAL_STORAGE',
      groupLabel: 'Akses Penyimpanan Penuh',
      severity: Severity.danger,
      reason: 'Akses semua file di perangkat; hanya wajar untuk pengelola file.'),
  'android.permission.READ_MEDIA_IMAGES': PermissionRule(
      permission: 'android.permission.READ_MEDIA_IMAGES',
      groupLabel: 'Foto',
      severity: Severity.info,
      reason: 'Membaca galeri foto.'),
  'android.permission.READ_MEDIA_VIDEO': PermissionRule(
      permission: 'android.permission.READ_MEDIA_VIDEO',
      groupLabel: 'Video',
      severity: Severity.info,
      reason: 'Membaca video di galeri.'),
  'android.permission.READ_MEDIA_AUDIO': PermissionRule(
      permission: 'android.permission.READ_MEDIA_AUDIO',
      groupLabel: 'Audio',
      severity: Severity.info,
      reason: 'Membaca file musik/audio.'),

  // ===== Hak istimewa / administratif =====
  'android.permission.SYSTEM_ALERT_WINDOW': PermissionRule(
      permission: 'android.permission.SYSTEM_ALERT_WINDOW',
      groupLabel: 'Tampil di Atas Aplikasi',
      severity: Severity.danger,
      reason: 'Bisa menampilkan overlay palsu (phishing overlay) di aplikasi lain.'),
  'android.permission.BIND_ACCESSIBILITY_SERVICE': PermissionRule(
      permission: 'android.permission.BIND_ACCESSIBILITY_SERVICE',
      groupLabel: 'Layanan Aksesibilitas',
      severity: Severity.danger,
      reason: 'Baca layar & otomatisasi sentuhan; vektor malware penyadap paling umum.'),
  'android.permission.BIND_DEVICE_ADMIN': PermissionRule(
      permission: 'android.permission.BIND_DEVICE_ADMIN',
      groupLabel: 'Admin Perangkat',
      severity: Severity.danger,
      reason: 'Hak mengunci/hapus data; tidak boleh dimiliki aplikasi biasa.'),
  'android.permission.REQUEST_INSTALL_PACKAGES': PermissionRule(
      permission: 'android.permission.REQUEST_INSTALL_PACKAGES',
      groupLabel: 'Instal Aplikasi Lain',
      severity: Severity.danger,
      reason: 'Bisa menginstal APK diam-diam (jalur utama dropper malware).'),
  'android.permission.WRITE_SETTINGS': PermissionRule(
      permission: 'android.permission.WRITE_SETTINGS',
      groupLabel: 'Ubah Pengaturan',
      severity: Severity.warning,
      reason: 'Mengubah sistem pengaturan perangkat.'),
  'android.permission.REQUEST_DELETE_PACKAGES': PermissionRule(
      permission: 'android.permission.REQUEST_DELETE_PACKAGES',
      groupLabel: 'Hapus Aplikasi',
      severity: Severity.warning,
      reason: 'Menghapus aplikasi lain tanpa konfirmasi.'),
  'android.permission.INSTALL_PACKAGES': PermissionRule(
      permission: 'android.permission.INSTALL_PACKAGES',
      groupLabel: 'Instal Paket (Sistem)',
      severity: Severity.danger,
      reason: 'Izin level sistem untuk memasang paket.'),
  'android.permission.READ_INSTALL_SESSIONS': PermissionRule(
      permission: 'android.permission.READ_INSTALL_SESSIONS',
      groupLabel: 'Sesi Instalasi',
      severity: Severity.info,
      reason: 'Melihat aplikasi apa saja yang sedang diinstal.'),

  // ===== Akun & notifikasi =====
  'android.permission.GET_ACCOUNTS': PermissionRule(
      permission: 'android.permission.GET_ACCOUNTS',
      groupLabel: 'Daftar Akun',
      severity: Severity.warning,
      reason: 'Mengambil daftar akun Google/email di perangkat.'),
  'android.permission.POST_NOTIFICATIONS': PermissionRule(
      permission: 'android.permission.POST_NOTIFICATIONS',
      groupLabel: 'Notifikasi',
      severity: Severity.info,
      reason: 'Mengirim notifikasi (bisa dipakai iklan berbahaya).'),
  'android.permission.BIND_NOTIFICATION_LISTENER_SERVICE': PermissionRule(
      permission: 'android.permission.BIND_NOTIFICATION_LISTENER_SERVICE',
      groupLabel: 'Pendengar Notifikasi',
      severity: Severity.danger,
      reason: 'Membaca semua notifikasi masuk, termasuk OTP/2FA.'),
};

Severity severityFromPermission(String perm) =>
    kPermissionRules[perm]?.severity ?? Severity.info;

PermissionRule? ruleFor(String perm) => kPermissionRules[perm];
