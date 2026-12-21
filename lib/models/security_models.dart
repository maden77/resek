/// Model data hasil pemindaian Garda Security.
library;

enum Severity { safe, warning, danger, info }

enum FindingSource { device, apps, network, storage }

class AppInfo {
  final String packageName;
  final String appName;
  final String version;
  final int versionCode;
  final int targetSdk;
  final bool systemApp;
  final bool canInstall;
  final List<String> permissions;
  final int firstInstallMs;
  final int lastUpdateMs;
  final String installer;

  const AppInfo({
    required this.packageName,
    required this.appName,
    required this.version,
    required this.versionCode,
    required this.targetSdk,
    required this.systemApp,
    required this.canInstall,
    required this.permissions,
    required this.firstInstallMs,
    required this.lastUpdateMs,
    required this.installer,
  });

  factory AppInfo.fromMap(Map<dynamic, dynamic> m) => AppInfo(
        packageName: m['package'] ?? '',
        appName: m['name'] ?? '',
        version: m['version'] ?? '',
        versionCode: (m['versionCode'] ?? 0) as int,
        targetSdk: (m['targetSdk'] ?? 0) as int,
        systemApp: m['system'] == true,
        canInstall: m['canInstall'] == true,
        permissions: (m['perms'] as List? ?? []).cast<String>(),
        firstInstallMs: (m['firstInstall'] ?? 0) as int,
        lastUpdateMs: (m['lastUpdate'] ?? 0) as int,
        installer: m['installer'] ?? '',
      );
}

class DeviceStatus {
  final String model;
  final String manufacturer;
  final String androidVersion;
  final int sdkInt;
  final String securityPatch;
  final bool screenLock;
  final bool rooted;
  final List<String> rootSignals;
  final bool adbEnabled;
  final bool testKeys;
  final bool supported; // false di iOS (sandbox)

  const DeviceStatus({
    required this.model,
    required this.manufacturer,
    required this.androidVersion,
    required this.sdkInt,
    required this.securityPatch,
    required this.screenLock,
    required this.rooted,
    required this.rootSignals,
    required this.adbEnabled,
    required this.testKeys,
    required this.supported,
  });

  factory DeviceStatus.fromMap(Map<dynamic, dynamic> m) => DeviceStatus(
        model: m['model'] ?? '',
        manufacturer: m['manufacturer'] ?? '',
        androidVersion: m['release'] ?? '',
        sdkInt: (m['sdk'] ?? 0) as int,
        securityPatch: m['patch'] ?? '',
        screenLock: m['screenLock'] == true,
        rooted: m['rooted'] == true,
        rootSignals: (m['rootSignals'] as List? ?? []).cast<String>(),
        adbEnabled: m['adb'] == true,
        testKeys: m['testKeys'] == true,
        supported: m['supported'] == true,
      );
}

class NetworkInfo {
  final String type; // wifi, cellular, vpn, none, unknown
  final bool vpnActive;
  final String ssid;
  final String security; // open, wpa2, wpa3, unknown
  final bool reachable;
  final int latencyMs;
  final bool supported;

  const NetworkInfo({
    required this.type,
    required this.vpnActive,
    required this.ssid,
    required this.security,
    required this.reachable,
    required this.latencyMs,
    required this.supported,
  });

  factory NetworkInfo.fromMap(Map<dynamic, dynamic> m) => NetworkInfo(
        type: m['type'] ?? 'unknown',
        vpnActive: m['vpn'] == true,
        ssid: m['ssid'] ?? '',
        security: m['security'] ?? 'unknown',
        reachable: m['reachable'] == true,
        latencyMs: (m['latencyMs'] ?? 0) as int,
        supported: m['supported'] == true,
      );
}

class StorageIssue {
  final String path;
  final String name;
  final int sizeBytes;
  final int modifiedMs;
  final String kind; // apk, script, archive
  final String hash;

  const StorageIssue({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.modifiedMs,
    required this.kind,
    this.hash = '',
  });

  factory StorageIssue.fromMap(Map<dynamic, dynamic> m) => StorageIssue(
        path: m['path'] ?? '',
        name: m['name'] ?? '',
        sizeBytes: (m['size'] ?? 0) as int,
        modifiedMs: (m['modified'] ?? 0) as int,
        kind: m['kind'] ?? 'file',
        hash: m['hash'] ?? '',
      );
}

class StorageReport {
  final List<StorageIssue> apks;
  final List<StorageIssue> scripts;
  final int junkBytes;
  final int scannedFiles;
  final bool supported;

  const StorageReport({
    required this.apks,
    required this.scripts,
    required this.junkBytes,
    required this.scannedFiles,
    required this.supported,
  });

  factory StorageReport.fromMap(Map<dynamic, dynamic> m) => StorageReport(
        apks: (m['apks'] as List? ?? [])
            .map((e) => StorageIssue.fromMap(e as Map))
            .toList(),
        scripts: (m['scripts'] as List? ?? [])
            .map((e) => StorageIssue.fromMap(e as Map))
            .toList(),
        junkBytes: (m['junkBytes'] ?? 0) as int,
        scannedFiles: (m['scannedFiles'] ?? 0) as int,
        supported: m['supported'] == true,
      );
}

class Finding {
  final Severity severity;
  final FindingSource source;
  final String title;
  final String detail;
  final String suggestion;

  const Finding({
    required this.severity,
    required this.source,
    required this.title,
    required this.detail,
    required this.suggestion,
  });
}

class ScanReport {
  final int score;
  final List<Finding> findings;
  final int appCount;
  final int riskyAppCount;
  final StorageReport storage;
  final DateTime scannedAt;
  final String stageNote;

  const ScanReport({
    required this.score,
    required this.findings,
    required this.appCount,
    required this.riskyAppCount,
    required this.storage,
    required this.scannedAt,
    required this.stageNote,
  });
}

class PermissionRule {
  final String permission;
  final String groupLabel;
  final Severity severity;
  final String reason;

  const PermissionRule({
    required this.permission,
    required this.groupLabel,
    required this.severity,
    required this.reason,
  });
}

/// Satu entri log panggilan/SMS yang diblokir karena nomor tak dikenal.
class BlockEvent {
  final String type; // call, sms
  final String number;
  final String reason;
  final int atMs;

  const BlockEvent({
    required this.type,
    required this.number,
    required this.reason,
    required this.atMs,
  });

  factory BlockEvent.fromMap(Map<dynamic, dynamic> m) => BlockEvent(
        type: m['type'] ?? '',
        number: m['number'] ?? '',
        reason: m['reason'] ?? '',
        atMs: (m['at'] ?? 0) as int,
      );
}

/// Kandidat berkas sampah di penyimpanan.
class JunkFile {
  final String path;
  final String name;
  final int sizeBytes;
  final int modifiedMs;

  const JunkFile({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.modifiedMs,
  });

  factory JunkFile.fromMap(Map<dynamic, dynamic> m) => JunkFile(
        path: m['path'] ?? '',
        name: m['name'] ?? '',
        sizeBytes: (m['size'] ?? 0) as int,
        modifiedMs: (m['modified'] ?? 0) as int,
      );
}

class JunkReport {
  final int cacheBytes;
  final List<JunkFile> candidates;
  final int freedBytes;
  final int deletedFiles;
  final bool supported;

  const JunkReport({
    required this.cacheBytes,
    required this.candidates,
    this.freedBytes = 0,
    this.deletedFiles = 0,
    required this.supported,
  });

  factory JunkReport.fromMap(Map<dynamic, dynamic> m) => JunkReport(
        cacheBytes: (m['cacheBytes'] ?? 0) as int,
        candidates: (m['candidates'] as List? ?? [])
            .map((e) => JunkFile.fromMap(e as Map))
            .toList(),
        freedBytes: (m['freedBytes'] ?? 0) as int,
        deletedFiles: (m['deletedFiles'] ?? 0) as int,
        supported: m['supported'] == true,
      );
}

/// Status fitur blokir panggilan/SMS.
class BlockerState {
  final bool callBlock;
  final bool smsBlock;
  final bool contactPerm;
  final bool smsPerm;
  final bool supported;

  const BlockerState({
    required this.callBlock,
    required this.smsBlock,
    required this.contactPerm,
    required this.smsPerm,
    required this.supported,
  });

  factory BlockerState.fromMap(Map<dynamic, dynamic> m) => BlockerState(
        callBlock: m['callBlock'] == true,
        smsBlock: m['smsBlock'] == true,
        contactPerm: m['contactPerm'] == true,
        smsPerm: m['smsPerm'] == true,
        supported: m['supported'] == true,
      );
}
