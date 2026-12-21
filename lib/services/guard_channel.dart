import 'dart:io' show Platform;
import 'package:flutter/services.dart';
import '../models/security_models.dart';

/// Jembatan Dart <-> native (Android Kotlin / iOS Swift) melalui MethodChannel.
/// Nama channel harus sama persis dengan di sisi native.
class GuardChannel {
  GuardChannel._() {
    _channel.setMethodCallHandler(_onNativeCall);
  }
  static final GuardChannel instance = GuardChannel._();

  static const MethodChannel _channel = MethodChannel('garda/channel');

  /// Dipanggil native -> Dart (mis. event aplikasi baru terinstal).
  Future<dynamic> _onNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'onPackageAdded':
        final args = call.arguments as Map?;
        _packageAdded?.call(args?['package'] as String? ?? '');
        return true;
    }
    return null;
  }

  void Function(String package)? _packageAdded;
  set onPackageAdded(void Function(String package) cb) => _packageAdded = cb;

  bool get isAndroid => Platform.isAndroid;
  bool get isIOS => Platform.isIOS;

  // ---------------- Perangkat ----------------
  Future<DeviceStatus> getDeviceStatus() async {
    if (!isAndroid) return const DeviceStatus(
      model: '', manufacturer: 'Apple', androidVersion: '', sdkInt: 0,
      securityPatch: '', screenLock: false, rooted: false, rootSignals: [],
      adbEnabled: false, testKeys: false, supported: false,
    );
    try {
      final r = await _channel.invokeMapMethod<String, dynamic>('getDeviceStatus');
      return DeviceStatus.fromMap(r ?? {});
    } on PlatformException {
      return const DeviceStatus(
        model: '', manufacturer: '', androidVersion: '', sdkInt: 0,
        securityPatch: '', screenLock: false, rooted: false, rootSignals: [],
        adbEnabled: false, testKeys: false, supported: false,
      );
    }
  }

  // ---------------- Aplikasi ----------------
  Future<List<AppInfo>> getInstalledApps() async {
    if (!isAndroid) return const [];
    try {
      final r = await _channel.invokeListMethod<Map>('getInstalledApps') ?? [];
      return r.map((e) => AppInfo.fromMap(e)).toList();
    } on PlatformException {
      return const [];
    }
  }

  Future<bool> openAppSettings(String package) async {
    if (!isAndroid) return false;
    final r = await _channel.invokeMethod<bool>('openAppSettings', {'pkg': package});
    return r == true;
  }

  Future<bool> uninstallApp(String package) async {
    if (!isAndroid) return false;
    final r = await _channel.invokeMethod<bool>('uninstallApp', {'pkg': package});
    return r == true;
  }

  // ---------------- Jaringan ----------------
  Future<NetworkInfo> getNetworkInfo() async {
    if (!isAndroid) return const NetworkInfo(
        type: 'unknown', vpnActive: false, ssid: '', security: 'unknown',
        reachable: false, latencyMs: 0, supported: false);
    try {
      final r = await _channel.invokeMapMethod<String, dynamic>('getNetworkInfo');
      return NetworkInfo.fromMap(r ?? {});
    } on PlatformException {
      return const NetworkInfo(
          type: 'unknown', vpnActive: false, ssid: '', security: 'unknown',
          reachable: false, latencyMs: 0, supported: false);
    }
  }

  // ---------------- Penyimpanan ----------------
  Future<StorageReport> scanStorage() async {
    if (!isAndroid) return const StorageReport(
        apks: [], scripts: [], junkBytes: 0, scannedFiles: 0, supported: false);
    try {
      final r = await _channel.invokeMapMethod<String, dynamic>('scanStorage');
      return StorageReport.fromMap(r ?? {});
    } on PlatformException {
      return const StorageReport(
          apks: [], scripts: [], junkBytes: 0, scannedFiles: 0, supported: false);
    }
  }

  // ---------------- Proteksi real-time ----------------
  Future<bool> setRealtime(bool on) async {
    if (!isAndroid) return false;
    final r = await _channel.invokeMethod<bool>('setRealtime', {'on': on});
    return r == true;
  }

  Future<bool> getRealtimeState() async {
    if (!isAndroid) return false;
    final r = await _channel.invokeMethod<bool>('getRealtimeState');
    return r == true;
  }

  // ---------------- Blokir panggilan/SMS tak dikenal ----------------
  Future<BlockerState> getBlockerState() async {
    if (!isAndroid) {
      return const BlockerState(
          callBlock: false, smsBlock: false, contactPerm: false, smsPerm: false, supported: false);
    }
    try {
      final r = await _channel.invokeMapMethod<String, dynamic>('getBlockerState') ?? {};
      return BlockerState.fromMap(r);
    } on PlatformException {
      return const BlockerState(
          callBlock: false, smsBlock: false, contactPerm: false, smsPerm: false, supported: false);
    }
  }

  Future<bool> setBlocker({required bool call, required bool sms}) async {
    if (!isAndroid) return false;
    final r = await _channel.invokeMethod<bool>('setBlocker', {'call': call, 'sms': sms});
    return r == true;
  }

  Future<List<BlockEvent>> getBlockLog() async {
    if (!isAndroid) return const [];
    try {
      final r = await _channel.invokeListMethod<Map>('getBlockLog') ?? [];
      return r.map((e) => BlockEvent.fromMap(e)).toList();
    } on PlatformException {
      return const [];
    }
  }

  Future<bool> clearBlockLog() async {
    if (!isAndroid) return false;
    final r = await _channel.invokeMethod<bool>('clearBlockLog');
    return r == true;
  }

  Future<Map<String, bool>?> requestBlockerPermissions() async {
    if (!isAndroid) return null;
    final r = await _channel.invokeMapMethod<String, dynamic>('requestBlockerPermissions');
    return r?.map((k, v) => MapEntry(k, v == true));
  }

  Future<bool> openCallScreeningSettings() async {
    if (!isAndroid) return false;
    final r = await _channel.invokeMethod<bool>('openCallScreeningSettings');
    return r == true;
  }

  // ---------------- Pembersih sampah ----------------
  Future<JunkReport> getJunkReport() async {
    if (!isAndroid) return const JunkReport(cacheBytes: 0, candidates: [], supported: false);
    try {
      final r = await _channel.invokeMapMethod<String, dynamic>('getJunkReport') ?? {};
      return JunkReport.fromMap(r);
    } on PlatformException {
      return const JunkReport(cacheBytes: 0, candidates: [], supported: false);
    }
  }

  Future<JunkReport> cleanJunk() async {
    if (!isAndroid) return const JunkReport(cacheBytes: 0, candidates: [], supported: false);
    try {
      final r = await _channel.invokeMapMethod<String, dynamic>('cleanJunk') ?? {};
      return JunkReport.fromMap(r);
    } on PlatformException {
      return const JunkReport(cacheBytes: 0, candidates: [], supported: false);
    }
  }

  // ---------------- Riwayat (SharedPreferences native) ----------------
  Future<List<Map<String, dynamic>>> getHistory() async {
    final r = await _channel.invokeListMethod<Map>('getHistory') ?? [];
    return r.map((e) => e.cast<String, dynamic>()).toList();
  }

  Future<void> saveHistory(Map<String, dynamic> entry) async {
    await _channel.invokeMethod('saveHistory', entry);
  }
}

/// Format byte ke ukuran terbaca.
String formatBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB'];
  var size = bytes.toDouble();
  var i = 0;
  while (size >= 1024 && i < units.length - 1) {
    size /= 1024;
    i++;
  }
  return '${size.toStringAsFixed(size >= 100 ? 0 : 1)} ${units[i]}';
}
