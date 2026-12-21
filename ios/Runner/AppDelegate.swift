import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "garda/channel",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call: call, result: result)
    }
  }

  private func handle(call: FlutterMethodCall, result: FlutterResult) {
    switch call.method {
    case "getDeviceStatus":
      result(deviceStatus())
    case "getNetworkInfo":
      result([
        "supported": false, "type": "unknown", "vpn": false,
        "ssid": "", "security": "unknown"
      ])
    case "scanStorage":
      result([
        "supported": false, "apks": [] as [[String: Any]],
        "scripts": [] as [[String: Any]], "junkBytes": 0, "scannedFiles": 0
      ])
    case "getInstalledApps":
      // iOS sandbox: aplikasi lain tidak dapat dibaca.
      result(nil)
    case "openAppSettings":
      if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url)
      }
      result(false)
    case "uninstallApp":
      result(false)
    case "setRealtime":
      result(false)
    case "getRealtimeState":
      result(false)
    case "getHistory":
      result(history())
    case "saveHistory":
      if let entry = call.arguments as? [String: Any] { saveHistory(entry) }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // Pemeriksaan jailbreak (sandbox iOS sangat terbatas; hanya heuristik berkas).
  private func jailbreak() -> (Bool, [String]) {
    let paths = [
      "/Applications/Cydia.app",
      "/private/var/stash",
      "/private/var/lib/apt",
      "/usr/sbin/sshd",
      "/private/var/mobile/Library/SBSettings/Themes",
      "/private/var/mobile/substrate",
      "/var/jb"
    ]
    var hits: [String] = []
    for p in paths where FileManager.default.fileExists(atPath: p) { hits.append(p) }
    return (!hits.isEmpty, hits)
  }

  private func deviceStatus() -> [String: Any] {
    let (jb, signals) = jailbreak()
    return [
      "model": UIDevice.current.model,
      "manufacturer": "Apple",
      "release": UIDevice.current.systemVersion,
      "sdk": 0,
      "patch": "",
      "screenLock": false,
      "rooted": jb,
      "rootSignals": signals,
      "adb": false,
      "testKeys": false,
      "supported": false
    ]
  }

  private func history() -> [[String: Any]] {
    UserDefaults.standard.array(forKey: "garda_history") as? [[String: Any]] ?? []
  }

  private func saveHistory(_ entry: [String: Any]) {
    var h = UserDefaults.standard.array(forKey: "garda_history") as? [[String: Any]] ?? []
    h.append(entry)
    if h.count > 20 { h.removeFirst(h.count - 20) }
    UserDefaults.standard.set(h, forKey: "garda_history")
  }
}
