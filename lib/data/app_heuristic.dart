import '../models/security_models.dart';

/// Heuristik paket aplikasi (PUA/adware/junkware) berbasis nama paket.
/// Bukan database signature cloud; membantu menandai aplikasi yang pola
/// namanya lazim dipakai utilitas iklan/booster yang sering minta izin berlebih.

const List<String> _safePrefixes = [
  'com.google.',
  'com.android.',
  'com.samsung.',
  'com.huawei.',
  'com.xiaomi.',
  'com.miui.',
  'com.oppo.',
  'com.vivo.',
  'com.oneplus.',
  'com.motorola.',
  'com.lge.',
  'org.telegram.',
  'com.whatsapp.',
  'com.instagram.',
  'com.facebook.',
  'com.microsoft.',
  'com.spotify.',
  'com.netflix.',
  'id.garda.',
];

const List<String> _suspiciousKeywords = [
  'antivirus', 'virus', 'cleaner', 'booster', 'ramclean', 'master',
  'applock', 'locker', 'applocker', 'security', 'shield', 'vpn',
  'hotspot', 'wifimaster', 'speedbooster', 'cooler', 'batterysaver',
  'junk', 'duplicate', 'prank', 'funlock', 'flashlight', 'wallpaper',
];

class HeuristicResult {
  final int risk; // 0 aman, 1 perlu dicek, 2 berisiko
  final String? reason;
  const HeuristicResult({required this.risk, this.reason});
}

HeuristicResult evaluateAppHeuristic(AppInfo app) {
  final pkg = app.packageName.toLowerCase();
  if (_safePrefixes.any((p) => pkg.startsWith(p.toLowerCase()))) {
    return const HeuristicResult(risk: 0);
  }
  final hits = _suspiciousKeywords.where((k) => pkg.contains(k)).toList();
  if (hits.isNotEmpty && !app.systemApp) {
    return HeuristicResult(
      risk: 2,
      reason: 'Nama paket mengandung kata "${hits.first}" — pola umum aplikasi utilitas/iklan (PUA). Periksa izin dan reputasinya.',
    );
  }
  if (app.canInstall && !app.systemApp) {
    return const HeuristicResult(
      risk: 2,
      reason: 'Memiliki izin REQUEST_INSTALL_PACKAGES (bisa memasang APK lain).',
    );
  }
  return const HeuristicResult(risk: 0);
}
