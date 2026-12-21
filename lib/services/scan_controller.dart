import 'package:flutter/foundation.dart';
import '../data/app_heuristic.dart';
import '../data/permission_rules.dart';
import '../models/security_models.dart';
import 'guard_channel.dart';

/// Mengorkestrasi pemindaian: perangkat -> aplikasi -> izin -> jaringan -> berkas.
class ScanController extends ChangeNotifier {
  final GuardChannel _ch = GuardChannel.instance;

  bool running = false;
  double progress = 0;
  String stage = 'Siap';
  String statusText = 'Tekan "Pindai Sekarang" untuk memeriksa perangkat.';

  DeviceStatus? device;
  NetworkInfo? network;
  StorageReport? storage;
  List<AppInfo> apps = [];
  final Set<String> riskyPackages = {};
  final Map<String, int> appRiskScore = {}; // 0 aman, makin tinggi makin berisiko
  List<Finding> findings = [];
  int score = 100;
  DateTime? lastScan;

  List<AppInfo> get userApps => apps.where((e) => !e.systemApp).toList();
  List<AppInfo> get systemApps => apps.where((e) => e.systemApp).toList();

  Future<void> runScan() async {
    if (running) return;
    running = true;
    progress = 0;
    findings = [];
    riskyPackages.clear();
    appRiskScore.clear();
    notifyListeners();

    void emitStage(String label, double p) {
      stage = label;
      progress = p;
      statusText = label;
      notifyListeners();
    }

    try {
      // 1. Perangkat
      emitStage('Memeriksa keamanan perangkat…', 0.08);
      device = await _ch.getDeviceStatus();
      _assessDevice(device!);
      await Future.delayed(const Duration(milliseconds: 350));

      // 2. Aplikasi
      emitStage('Memindai aplikasi terpasang…', 0.30);
      apps = await _ch.getInstalledApps();
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 300));

      // 3. Analisis izin
      emitStage('Menganalisis izin aplikasi…', 0.55);
      _assessApps();
      await Future.delayed(const Duration(milliseconds: 300));

      // 4. Jaringan
      emitStage('Memeriksa koneksi jaringan…', 0.72);
      network = await _ch.getNetworkInfo();
      _assessNetwork(network!);
      await Future.delayed(const Duration(milliseconds: 250));

      // 5. Berkas
      emitStage('Memindai berkas penyimpanan…', 0.88);
      storage = await _ch.scanStorage();
      _assessStorage(storage!);
      await Future.delayed(const Duration(milliseconds: 250));

      // 6. Skor
      emitStage('Menyusun laporan keamanan…', 0.98);
      _computeScore();
      lastScan = DateTime.now();
      await _ch.saveHistory({
        'at': lastScan!.millisecondsSinceEpoch,
        'score': score,
        'apps': apps.length,
        'risky': riskyPackages.length,
        'findings': findings.length,
      });
      progress = 1;
      stage = 'Selesai';
      running = false;
      notifyListeners();
    } catch (e) {
      running = false;
      statusText = 'Pemindaian terhenti: $e';
      notifyListeners();
    }
  }

  void _assessDevice(DeviceStatus d) {
    if (!d.supported) {
      findings.add(const Finding(
        severity: Severity.info,
        source: FindingSource.device,
        title: 'Mode iOS: beberapa pemeriksaan dibatasi Apple',
        detail: 'iOS mengunci akses aplikasi ke daftar aplikasi lain dan berkas sistem.',
        suggestion: 'Gunakan bagian checklist privasi di Pengaturan, dan selalu perbarui iOS.',
      ));
      return;
    }
    if (d.rooted) {
      findings.add(Finding(
        severity: Severity.danger,
        source: FindingSource.device,
        title: 'Perangkat terdeteksi sudah di-root',
        detail: 'Sinyal: ${d.rootSignals.join(', ')}. Root menghapus proteksi kunci sistem.',
        suggestion: 'Unroot jika tidak diperlukan; pasang hanya dari sumber terpercaya dan aktifkan Google Play Protect.',
      ));
    }
    if (d.adbEnabled) {
      findings.add(const Finding(
        severity: Severity.warning,
        source: FindingSource.device,
        title: 'Debug USB (ADB) aktif',
        detail: 'Laptop/perangkat lain bisa mengakses data lewat kabel USB.',
        suggestion: 'Matikan Opsi Pengembang > Debug USB bila tidak dipakai.',
      ));
    }
    if (!d.screenLock) {
      findings.add(const Finding(
        severity: Severity.warning,
        source: FindingSource.device,
        title: 'Tidak ada kunci layar',
        detail: 'Siapa pun yang memegang HP bisa membuka seluruh data.',
        suggestion: 'Aktifkan PIN/Pattern/Fingerprint di Pengaturan > Keamanan.',
      ));
    }
    if (d.testKeys) {
      findings.add(const Finding(
        severity: Severity.warning,
        source: FindingSource.device,
        title: 'Firmware tidak resmi (test-keys)',
        detail: 'Build sistem tidak ditandatangani pabrikan — kemungkinan ROM modif.',
        suggestion: 'Pastikan ROM berasal dari sumber komunitas tepercaya dan perbarui keamanannya.',
      ));
    }
    if (d.sdkInt > 0 && d.sdkInt < 29) {
      findings.add(Finding(
        severity: Severity.warning,
        source: FindingSource.device,
        title: 'Versi Android lama (API ${d.sdkInt})',
        detail: 'Tanpa patch keamanan terbaru, celah sulit ditutup aplikasi.',
        suggestion: 'Periksa pembaruan sistem di Pengaturan > Sistem > Pembaruan.',
      ));
    }
  }

  void _assessApps() {
    for (final app in apps) {
      var risk = 0;
      var hasDanger = false;
      var warnCount = 0;
      final badPerms = <String>[];
      for (final p in app.permissions) {
        final rule = ruleFor(p);
        if (rule == null) continue;
        if (rule.severity == Severity.danger) {
          risk += 3;
          hasDanger = true;
          badPerms.add('${rule.groupLabel} (tinggi)');
        } else if (rule.severity == Severity.warning) {
          risk += 1;
          warnCount++;
          badPerms.add(rule.groupLabel);
        }
      }
      if (warnCount >= 3) risk += 1;

      final heur = evaluateAppHeuristic(app);
      if (heur.risk == 2) risk += 4;

      appRiskScore[app.packageName] = risk;
      final suspicious = hasDanger || warnCount >= 3 || heur.risk == 2;
      if (suspicious) riskyPackages.add(app.packageName);

      if (!app.systemApp) {
        if (app.canInstall) {
          findings.add(Finding(
            severity: Severity.danger,
            source: FindingSource.apps,
            title: '${app.appName} dapat memasang aplikasi lain',
            detail: 'Memegang REQUEST_INSTALL_PACKAGES — jalur umum dropper malware/PUA.',
            suggestion: 'Copot jika tidak diperlukan; hanya toko resmi yang seharusnya punya izin ini.',
          ));
        }
        if (heur.risk == 2 && heur.reason != null) {
          findings.add(Finding(
            severity: Severity.warning,
            source: FindingSource.apps,
            title: '${app.appName} berpotensi PUA/iklan',
            detail: '${heur.reason} Paket: ${app.packageName}',
            suggestion: 'Periksa nama developer, jumlah unduhan, dan izin sebelum dipakai.',
          ));
        } else if (hasDanger) {
          findings.add(Finding(
            severity: Severity.warning,
            source: FindingSource.apps,
            title: '${app.appName} memakai izin sensitif',
            detail: 'Izin: ${badPerms.take(5).join(', ')}.',
            suggestion: 'Buka detail aplikasi dan cabut izin yang tidak sesuai fungsinya.',
          ));
        }
      }
    }
    if (apps.isEmpty) {
      findings.add(const Finding(
        severity: Severity.info,
        source: FindingSource.apps,
        title: 'Daftar aplikasi tidak terbaca',
        detail: 'Izin visibilitas paket (QUERY_ALL_PACKAGES) belum disetujui oleh kebijakan toko, atau perangkat iOS.',
        suggestion: 'Pada Android, izinkan permintaan saat pertama dibuka; di iOS fitur ini tidak tersedia.',
      ));
    }
  }

  void _assessNetwork(NetworkInfo n) {
    if (!n.supported) return;
    if (n.type == 'none') {
      findings.add(const Finding(
        severity: Severity.info,
        source: FindingSource.network,
        title: 'Tidak ada jaringan aktif',
        detail: 'Perangkat sedang offline.',
        suggestion: 'Hubungi Wi-Fi/seluler lalu pindai ulang.',
      ));
    } else if (n.security == 'open' && n.type == 'wifi') {
      findings.add(const Finding(
        severity: Severity.warning,
        source: FindingSource.network,
        title: 'Wi-Fi terbuka tanpa sandi',
        detail: 'Jaringan hotspot publik tidak terenkripsi; lalu lintas mudah disadap.',
        suggestion: 'Hindari transaksi perbankan di Wi-Fi publik; gunakan VPN tepercaya.',
      ));
    } else if (n.security == 'unknown' && n.type == 'wifi') {
      findings.add(const Finding(
        severity: Severity.info,
        source: FindingSource.network,
        title: 'Tipe keamanan Wi-Fi tidak terbaca',
        detail: 'Android membatasi SSID/info keamanan pada versi baru.',
        suggestion: 'Pastikan router memakai WPA2/WPA3, bukan WEP/terbuka.',
      ));
    } else if (n.type != 'none' && !n.reachable) {
      findings.add(const Finding(
        severity: Severity.warning,
        source: FindingSource.network,
        title: 'Jaringan tidak merespons uji konektivitas',
        detail: 'Terhubung ke Wi-Fi/seluler tetapi HTTP 204 ke layanan uji gagal (gateway/portal captive atau sinyal buruk).',
        suggestion: 'Muat ulang portal login hotspot bila di tempat umum; hindari mengisi data sensitif.',
      ));
    }
    if (n.vpnActive) {
      findings.add(const Finding(
        severity: Severity.safe,
        source: FindingSource.network,
        title: 'VPN aktif',
        detail: 'Lalu lintas Anda terlindungi terowongan VPN.',
        suggestion: 'Pertahankan saat memakai jaringan publik.',
      ));
    }
  }

  void _assessStorage(StorageReport s) {
    if (!s.supported) return;
    for (final apk in s.apks.take(5)) {
      findings.add(Finding(
        severity: Severity.warning,
        source: FindingSource.storage,
        title: 'Berkas APK tersimpan di penyimpanan',
        detail: '${apk.name} (${formatBytes(apk.sizeBytes)}) di ${apk.path}',
        suggestion: 'Hapus APK yang tidak dikenal; sumber tidak resmi adalah jalur malware umum.',
      ));
    }
    for (final sc in s.scripts.take(3)) {
      findings.add(Finding(
        severity: Severity.warning,
        source: FindingSource.storage,
        title: 'Berkas skrip mencurigakan',
        detail: '${sc.name} di ${sc.path}',
        suggestion: 'Hapus jika bukan Anda yang membuatnya; skrip bisa menjalankan perintah berbahaya.',
      ));
    }
  }

  void _computeScore() {
    var deduction = 0;
    final d = device;
    if (d != null && d.supported) {
      if (d.rooted) deduction += 40;
      if (d.adbEnabled) deduction += 12;
      if (!d.screenLock) deduction += 12;
      if (d.testKeys) deduction += 8;
      if (d.sdkInt > 0 && d.sdkInt < 29) deduction += 8;
    }
    final n = network;
    if (n != null && n.supported && n.security == 'open' && n.type == 'wifi') deduction += 8;
    if (n != null && n.supported && n.type != 'none' && !n.reachable) deduction += 6;

    deduction += (riskyPackages.length * 4).clamp(0, 24);
    final installers = apps.where((a) => !a.systemApp && a.canInstall).length;
    deduction += (installers * 8).clamp(0, 16);
    final s = storage;
    if (s != null && s.supported) {
      deduction += (s.apks.length * 3).clamp(0, 15);
      deduction += (s.scripts.length * 2).clamp(0, 8);
    }
    score = (100 - deduction).clamp(0, 100);
  }

  String get statusLabel {
    if (score >= 85) return 'Aman';
    if (score >= 65) return 'Perlu Perhatian';
    return 'Berisiko';
  }

  String get lastScanText {
    if (lastScan == null) return 'Belum pernah dipindai';
    final d = DateTime.now().difference(lastScan!);
    if (d.inMinutes < 1) return 'Baru saja';
    if (d.inHours < 1) return '${d.inMinutes} menit lalu';
    if (d.inDays < 1) return '${d.inHours} jam lalu';
    return '${d.inDays} hari lalu';
  }
}
