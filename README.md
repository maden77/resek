# Garda Security — Aplikasi Keamanan Perangkat (gaya Malwarebytes / Bitdefender)

![Build APK & AAB](https://github.com/maden77/resek/actions/workflows/build-apk.yml/badge.svg)

Aplikasi Flutter lintas platform: **Android (APK & AAB)** dan **iOS (source siap IPA)**.
Fokus: audit keamanan lokal — analisis aplikasi & izin sensitif, cek root/jailbreak,
kunci layar, debug USB, jaringan Wi-Fi/VPN, dan pemindaian berkas berisiko.

> **Package ID:** `id.garda.garda_security` · **Versi:** 1.1.0+2 · **Bahasa UI:** Indonesia

---

## 1. Fitur

| Modul | Android | iOS |
|---|---|---|
| Skor keamanan 0–100 (dashboard) | ✅ | Sebagian (root/jailbreak check) |
| Pindai penuh bertahap dengan progres | ✅ | Sebagian (sandbox Apple membatasi) |
| Daftar aplikasi + analisis izin berisiko | ✅ | ❌ (sandbox iOS) |
| Detail izin & buka pengaturan aplikasi | ✅ | Sebagian |
| Uninstall aplikasi pengguna | ✅ | ❌ |
| Cek root, kunci layar, debug USB, test-keys | ✅ | Cek jailbreak (heuristik berkas) |
| Cek Wi-Fi (tipe keamanan WPA2/WPA3/terbuka) & VPN | ✅ | ❌ |
| Uji konektivitas internet nyata (HTTP 204) + ukur latensi (ms) | ✅ | ❌ |
| Tandai aplikasi berizin pasang paket (`REQUEST_INSTALL_PACKAGES`) + sumber installer | ✅ | ❌ |
| Heuristik PUA/adware berdasarkan pola nama paket (`lib/data/app_heuristic.dart`) | ✅ | ❌ |
| Hash SHA-256 setiap berkas APK yang ditemukan di penyimpanan | ✅ | ❌ |
| Blokir panggilan dari nomor yang tidak ada di kontak (CallScreeningService) | ✅ | ❌ |
| Catat dan beri peringatan SMS dari nomor tidak dikenal | ✅ | Sebagian |
| Riwayat nomor panggilan/SMS yang diblokir | ✅ | ❌ |
| Pembersih cache aplikasi + berkas sampah (.tmp/.log/.bak/.crdownload/…) | ✅ | Sebagian |
| Pindai berkas APK & skrip mencurigakan di penyimpanan | ✅ | ❌ |
| Proteksi real-time: notifikasi aplikasi baru berizin sensitif (foreground service) | ✅ | ❌ |
| Riwayat pemindaian (20 terakhir) | ✅ | ✅ (UserDefaults) |
| Checklist privasi & referensi izin sensitif | ✅ | ✅ |

### Tingkat risiko izin yang dipetakan
SMS (baca/kirim), mikrofon, kamera, lokasi latar belakang, aksesibilitas,
overlay di atas aplikasi, admin perangkat, pemasangan paket, penyimpanan penuh,
pendengar notifikasi, kontak, dll. (lihat `lib/data/permission_rules.dart`).

---

## 2. Arsitektur

```
lib/
  main.dart                    # Shell navigasi (4 tab)
  theme.dart                   # Tema gelap navy/teal
  models/security_models.dart  # Model data (AppInfo, DeviceStatus, Finding, dll)
  data/permission_rules.dart   # Basis aturan izin berbasis risiko
  services/guard_channel.dart  # MethodChannel 'garda/channel'
  services/scan_controller.dart # Orkestrasi pemindaian + skor
  widgets/                     # ScoreRing, FindingTile, QuickCard
  screens/                     # Beranda, Pindai, Aplikasi, Pengaturan

android/.../MainActivity.kt    # Semua handler channel native
android/.../GuardService.kt     # Foreground service pantau instalasi paket
ios/Runner/AppDelegate.swift    # Handler channel iOS (fallback sandbox)
```

Komunikasi Dart ↔ native memakai `MethodChannel` bernama **`garda/channel`**.

---

## 3. Build Artefak

### Prasyarat
- Flutter SDK 3.50+ (Dart 3.14+)
- Android Studio / Android SDK: platform-tools, platforms;android-35/36, build-tools;35.0.0, JDK 17
- IPA: **macOS + Xcode 16+** (wajib; tidak bisa dibangun di Linux/Windows)

### APK (sideload)
```bash
flutter pub get
flutter build apk --release
# Hasil: build/app/outputs/flutter-apk/app-release.apk
```

### AAB (Google Play)
```bash
flutter build appbundle --release
# Hasil: build/app/outputs/bundle/release/app-release.aab
```

### Build otomatis GitHub Actions
File `.github/workflows/build-apk.yml` otomatis membuat **APK release** dan **AAB**
setiap push ke branch `main` (atau manual lewat *Run workflow*). Unduh artefak
dari tab **Actions → teratas → Artifacts**. Rilis CI masih memakai debug key;
ganti dengan upload keystore sebelum distribusi ke Play Store.

### Rilis otomatis lewat tag (GitHub Releases)
File `.github/workflows/release-tag.yml` membuat **GitHub Release** lengkap dengan
APK dan AAB setiap tag `v*.*.*` di-push:
```bash
git tag -a v1.1.0 -m "Garda Security 1.1.0"
git push origin v1.1.0
```
Setelah workflow selesai, unduh `garda-security-vX.Y.Z-release.apk` dan
`garda-security-vX.Y.Z-release.aab` dari halaman **Releases** repo.

### IPA (App Store / TestFlight) — di macOS
```bash
cd ios
pod install          # jika belum ada Pods
cd ..
flutter build ios --release --no-codesign
# Buka ios/Runner.xcworkspace di Xcode → pilih device/Any iOS Device
# Product → Archive → Distribute App → Ad Hoc / App Store
# Atau codesign manual lalu export IPA:
xcodebuild -exportArchive -archivePath build/ios/archive/Runner.xcarchive \
  -exportOptionsPlist ExportOptions.plist -exportPath build/ios/ipa
```

### Signing rilis (WAJIB untuk Play Store)
Bawaan build memakai debug key. Buat keystore sendiri:
```bash
keytool -genkey -v -keystore ~/garda-upload.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias garda
```
Lalu di `android/key.properties` dan `android/app/build.gradle.kts`
(ruang signing dirilis sudah disiapkan dengan komentar di file gradle).

### Verifikasi artefak hasil build
```bash
# APK: pastikan tersign v2 dan ter-align
build-tools/35.0.0/apksigner verify -v app-release.apk
build-tools/35.0.0/zipalign -c -v 4 app-release.apk
# AAB: pastikan arsip utuh
unzip -t app-release.aab
# Analisis statis Dart (tanpa error/warning pada rilis ini)
flutter analyze
```
Hasil yang diharapkan: `Verified using v2 scheme: true`, zipalign
`Verification successful`, AAB `No errors detected`, `flutter analyze`
tanpa error/warning (info-level lint material saja).

Catatan integrasi nyata (bukan UI tiruan): semua angka berasal dari API
perangkat sungguhan — `PackageManager`, `KeyguardManager`,
`ConnectivityManager`/`WifiManager`, pembacaan berkas lokal dengan
`MessageDigest` SHA-256, dan uji HTTP 204 ke jaringan publik.

---

## 4. Izin Android yang dipakai & catatan kebijakan

- `QUERY_ALL_PACKAGES` — untuk menghitung seluruh aplikasi. **Google Play
  membatasi izin ini**; saat mengirim ke Play Store, isi formulir deklarasi
  "security/antivirus use case", atau batasi pemindaian ke aplikasi pengguna.
- `FOREGROUND_SERVICE_SPECIAL_USE` + `POST_NOTIFICATIONS` — layanan pemantau real-time.
- `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE` — analisis jaringan.
- `READ_CONTACTS` — mengenali nomor yang ada di buku kontak (agar kontak tidak diblokir).
- `RECEIVE_SMS`, `READ_SMS` — memindai pengirim SMS untuk fitur peringatan nomor asing.
  Tidak ada izin kirim SMS.
- Tidak memerlukan akses SMS/Kontak sebagai isi pesan; aplikasi hanya **membaca
  daftar izin** yang sudah diminta aplikasi lain, bukan datanya.

---

## 5. Batasan penting (kejujuran teknis)

Aplikasi ini adalah **alat audit & keamanan praktis berbasis aturan heuristik**,
**bukan mesin antivirus komersial**:

1. Tidak memiliki **basis data signature/virus cloud** seperti definisi
   Malwarebytes Premium / Bitdefender Total Security, sehingga tidak bisa
   menjanjikan deteksi malware zero-day.
2. Tidak menjalankan emulasi/sandbox berkas (dynamic analysis) dan tidak
   mengirim berkas ke scanner cloud.
3. Deteksi meliputi: izin berlebihan, tanda root, kelemahan konfigurasi
   (tanpa kunci layar, ADB aktif), Wi-Fi terbuka, APK/s skrip di penyimpanan,
   dan notifikasi instalasi aplikasi berisiko.
4. Untuk perlindungan setara produk komersial: kombinasikan dengan Google
   Play Protect, perbarui OS secara berkala, dan hindari sumber APK tidak resmi.
5. iOS dibatasi Apple sandbox: tidak ada daftar aplikasi lain, tidak ada
   pemindaian berkas sistem; fokusnya checklist privasi + cek jailbreak.
6. Blokir panggilan: aktif setelah Garda dipilih sebagai aplikasi **Caller ID &
   Spam** di Pengaturan sistem (tombol tersedia di tab Pengaturan). Pemblokiran
   SMS penuh (menghapus pesan masuk) hanya berlaku jika Garda menjadi aplikasi
   SMS default; tanpa status itu, fitur mencatat dan menampilkan peringatan.
7. Pembersih sampah menghapus cache milik aplikasi ini dan berkas ber-ekstensi
   sampah di folder publik; Android scoped storage mencegah aplikasi pihak ketiga
   menghapus cache aplikasi lain tanpa izin khusus.

---

## 6. Jalankan di pengembangan
```bash
flutter pub get
flutter run            # perangkat Android terhubung / emulator
flutter build apk --debug
```
