package id.garda.garda_security

import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Environment
import android.provider.Settings
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import android.Manifest
import java.io.File
import java.io.FileInputStream
import java.net.URL
import java.security.MessageDigest

class MainActivity : FlutterActivity() {

    private val channelName = "garda/channel"
    private lateinit var prefs: android.content.SharedPreferences
    private var pendingPermResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        prefs = getSharedPreferences("garda_prefs", Context.MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "getDeviceStatus" -> result.success(deviceStatus())
                    "getInstalledApps" -> result.success(installedApps())
                    "getNetworkInfo" -> result.success(networkInfo())
                    "scanStorage" -> result.success(storageScan())
                    "openAppSettings" -> {
                        openAppSettings(call.argument<String>("pkg"))
                        result.success(true)
                    }
                    "uninstallApp" -> {
                        uninstallApp(call.argument<String>("pkg"))
                        result.success(true)
                    }
                    "setRealtime" -> {
                        setRealtime(call.argument<Boolean>("on") == true)
                        result.success(true)
                    }
                    "getRealtimeState" -> result.success(prefs.getBoolean("realtime", false))
                    "getHistory" -> result.success(history())
                    "saveHistory" -> {
                        @Suppress("UNCHECKED_CAST")
                        saveHistory(call.arguments as Map<String, Any?>)
                        result.success(true)
                    }
                    "setBlocker" -> {
                        val args = (call.arguments as? Map<*, *>) ?: emptyMap<String, Any?>()
                        prefs.edit()
                            .putBoolean("block_unknown_calls", args["call"] == true)
                            .putBoolean("block_unknown_sms", args["sms"] == true)
                            .apply()
                        result.success(true)
                    }
                    "getBlockerState" -> result.success(blockerState())
                    "getBlockLog" -> result.success(BlockEvents.list(this))
                    "clearBlockLog" -> {
                        BlockEvents.clear(this)
                        result.success(true)
                    }
                    "requestBlockerPermissions" -> requestBlockerPermissions(result)
                    "openCallScreeningSettings" -> {
                        openCallScreeningSettings()
                        result.success(true)
                    }
                    "getJunkReport" -> result.success(junkReport())
                    "cleanJunk" -> result.success(cleanJunk())
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("NATIVE_ERROR", e.message, null)
            }
        }
    }

    // ---------------- Perangkat ----------------
    private fun deviceStatus(): Map<String, Any> {
        val kg = getSystemService(KEYGUARD_SERVICE) as KeyguardManager
        val signals = mutableListOf<String>()
        val rootPaths = listOf(
            "/system/xbin/su", "/system/bin/su", "/system/sbin/su", "/sbin/su",
            "/system/bin/magisk", "/sbin/magisk", "/data/adb/magisk",
            "/system/app/Magisk.apk", "/system/etc/init.d/99magisk"
        )
        for (p in rootPaths) if (File(p).exists()) signals.add(p)
        val adb = Settings.Global.getInt(contentResolver, Settings.Global.ADB_ENABLED, 0) == 1
        return mapOf(
            "model" to Build.MODEL,
            "manufacturer" to Build.MANUFACTURER,
            "release" to Build.VERSION.RELEASE,
            "sdk" to Build.VERSION.SDK_INT,
            "patch" to (Build.VERSION.SECURITY_PATCH ?: ""),
            "screenLock" to kg.isDeviceSecure,
            "rooted" to signals.isNotEmpty(),
            "rootSignals" to signals,
            "adb" to adb,
            "testKeys" to (Build.TAGS ?: "").contains("test-keys"),
            "supported" to true
        )
    }

    // ---------------- Aplikasi ----------------
    @Suppress("DEPRECATION")
    private fun installedApps(): List<Map<String, Any?>> {
        val pm = packageManager
        val flags = PackageManager.GET_PERMISSIONS
        val pkgs: List<PackageInfo> = if (Build.VERSION.SDK_INT >= 33) {
            pm.getInstalledPackages(PackageManager.PackageInfoFlags.of(flags.toLong()))
        } else {
            pm.getInstalledPackages(flags)
        }
        return pkgs.map { pi ->
            val appInfo = pi.applicationInfo
            mapOf(
                "package" to pi.packageName,
                "name" to (appInfo?.loadLabel(pm)?.toString() ?: pi.packageName),
                "version" to (pi.versionName ?: ""),
                "versionCode" to if (Build.VERSION.SDK_INT >= 28) pi.longVersionCode.toInt() else pi.versionCode,
                "targetSdk" to (appInfo?.targetSdkVersion ?: 0),
                "system" to (((appInfo?.flags ?: 0) and ApplicationInfo.FLAG_SYSTEM) != 0),
                "perms" to (pi.requestedPermissions?.toList() ?: emptyList<String>()),
                "canInstall" to (pi.requestedPermissions?.contains("android.permission.REQUEST_INSTALL_PACKAGES") == true),
                "firstInstall" to pi.firstInstallTime,
                "lastUpdate" to pi.lastUpdateTime,
                "installer" to (pm.getInstallerPackageName(pi.packageName) ?: "")
            )
        }
    }

    private fun openAppSettings(pkg: String?) {
        if (pkg.isNullOrBlank()) return
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
            .setData(Uri.parse("package:$pkg"))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }

    private fun uninstallApp(pkg: String?) {
        if (pkg.isNullOrBlank()) return
        val intent = Intent(Intent.ACTION_DELETE)
            .setData(Uri.parse("package:$pkg"))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }

    // ---------------- Jaringan ----------------
    @Suppress("DEPRECATION")
    private fun networkInfo(): Map<String, Any> {
        val cm = getSystemService(CONNECTIVITY_SERVICE) as ConnectivityManager
        var type = "none"
        var vpn = false
        var ssid = ""
        var security = "unknown"
        var reachable = false
        var latencyMs = 0

        val active = cm.activeNetwork
        val caps = active?.let { cm.getNetworkCapabilities(it) }
        if (caps != null) {
            vpn = caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
            when {
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> type = "wifi"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> type = "cellular"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> type = "ethernet"
            }
        }
        if (type == "wifi") {
            try {
                val wm = applicationContext.getSystemService(WIFI_SERVICE) as WifiManager
                val info = wm.connectionInfo
                val rawSsid = info.ssid ?: ""
                ssid = rawSsid.trim('"').takeIf { it.isNotBlank() && it != "<unknown ssid>" } ?: ""
                if (Build.VERSION.SDK_INT >= 28) {
                    security = when (info.currentSecurityType) {
                        WifiInfoCompat.SECURITY_TYPE_WPA3,
                        WifiInfoCompat.SECURITY_TYPE_WPA3_ENTERPRISE,
                        WifiInfoCompat.SECURITY_TYPE_OSEN -> "wpa3"
                        WifiInfoCompat.SECURITY_TYPE_PSK,
                        WifiInfoCompat.SECURITY_TYPE_EAP,
                        WifiInfoCompat.SECURITY_TYPE_WPA2 -> "wpa2"
                        WifiInfoCompat.SECURITY_TYPE_WEP -> "wep"
                        WifiInfoCompat.SECURITY_TYPE_OPEN -> "open"
                        else -> "unknown"
                    }
                }
            } catch (_: Exception) { }
        }
        // Uji konektivitas nyata (HTTP 204) + ukur latensi.
        if (type != "none") {
            try {
                val conn = URL("https://www.google.com/generate_204").openConnection() as java.net.HttpURLConnection
                conn.connectTimeout = 1500
                conn.readTimeout = 1500
                conn.instanceFollowRedirects = false
                val t0 = System.currentTimeMillis()
                conn.connect()
                val code = conn.responseCode
                latencyMs = (System.currentTimeMillis() - t0).toInt()
                reachable = code in 200..299
                conn.disconnect()
            } catch (_: Exception) { }
        }
        return mapOf(
            "type" to type, "vpn" to vpn, "ssid" to ssid, "security" to security,
            "reachable" to reachable, "latencyMs" to latencyMs, "supported" to true
        )
    }

    // ---------------- Berkas ----------------
    private fun storageScan(): Map<String, Any> {
        val apks = mutableListOf<Map<String, Any>>()
        val scripts = mutableListOf<Map<String, Any>>()
        var scanned = 0
        val maxFiles = 2500

        val roots = listOfNotNull(
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS),
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES),
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MOVIES),
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MUSIC)
        )

        fun walk(dir: File, depth: Int) {
            if (depth > 2 || scanned >= maxFiles) return
            val children = try { dir.listFiles() } catch (_: Exception) { null } ?: return
            for (f in children) {
                if (scanned >= maxFiles) return
                if (f.isDirectory) {
                    walk(f, depth + 1)
                } else {
                    scanned++
                    val ext = f.extension.lowercase()
                    when {
                        ext == "apk" -> apks.add(fileMap(f, "apk", sha256Hex(f)))
                        ext in setOf("bat", "sh", "js", "vbs", "ps1", "scr", "exe", "com", "msi", "jar") ->
                            scripts.add(fileMap(f, "script"))
                    }
                }
            }
        }
        roots.forEach { runCatching { walk(it, 0) } }

        var junk = 0L
        runCatching { junk += cacheDir.walk().filter { it.isFile }.sumOf { it.length() } }
        externalCacheDirs.forEach { dir ->
            runCatching { junk += dir?.walk()?.filter { it.isFile }?.sumOf { it.length() } ?: 0L }
        }

        return mapOf(
            "apks" to apks,
            "scripts" to scripts,
            "junkBytes" to junk,
            "scannedFiles" to scanned,
            "supported" to true
        )
    }

    private fun fileMap(f: File, kind: String, hash: String = ""): Map<String, Any> = mapOf(
        "path" to f.absolutePath,
        "name" to f.name,
        "size" to f.length(),
        "modified" to f.lastModified(),
        "kind" to kind,
        "hash" to hash
    )

    private fun sha256Hex(file: File): String {
        return runCatching {
            val md = MessageDigest.getInstance("SHA-256")
            FileInputStream(file).use { input ->
                val buf = ByteArray(8192)
                while (true) {
                    val n = input.read(buf)
                    if (n <= 0) break
                    md.update(buf, 0, n)
                }
            }
            md.digest().joinToString("") { "%02x".format(it) }
        }.getOrDefault("")
    }

    // ---------------- Real-time service ----------------
    private fun setRealtime(on: Boolean) {
        prefs.edit().putBoolean("realtime", on).apply()
        val svc = Intent(this, GuardService::class.java)
        if (on) {
            if (Build.VERSION.SDK_INT >= 26) startForegroundService(svc) else startService(svc)
        } else {
            stopService(svc)
        }
    }

    // ---------------- Blokir panggilan/SMS tak dikenal ----------------
    private fun blockerState(): Map<String, Any> {
        val contactOk = checkSelfPermission(Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED
        val smsOk = checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED
        return mapOf(
            "callBlock" to prefs.getBoolean("block_unknown_calls", false),
            "smsBlock" to prefs.getBoolean("block_unknown_sms", false),
            "contactPerm" to contactOk,
            "smsPerm" to smsOk,
            "supported" to true,
        )
    }

    private fun requestBlockerPermissions(result: MethodChannel.Result) {
        pendingPermResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(
                Manifest.permission.READ_CONTACTS,
                Manifest.permission.RECEIVE_SMS,
                Manifest.permission.READ_SMS,
            ),
            100,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 100) {
            val granted = permissions.indices.associate {
                permissions[it] to (grantResults.getOrNull(it) == PackageManager.PERMISSION_GRANTED)
            }
            pendingPermResult?.success(
                mapOf(
                    "contact" to (granted[Manifest.permission.READ_CONTACTS] == true),
                    "sms" to ((granted[Manifest.permission.RECEIVE_SMS] == true) ||
                            (granted[Manifest.permission.READ_SMS] == true)),
                ),
            )
            pendingPermResult = null
        }
    }

    private fun openCallScreeningSettings() {
        val intent = if (Build.VERSION.SDK_INT >= 29) {
            Intent("android.settings.MANAGE_DEFAULT_CALL_SCREENING_APP")
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(Uri.parse("package:$packageName"))
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        runCatching { startActivity(intent) }
    }

    // ---------------- Pembersih sampah ----------------
    private val junkExts = setOf("tmp", "log", "bak", "old", "temp", "cache", "crdownload", "part", "thumb")

    private fun junkReport(): Map<String, Any> {
        val candidates = mutableListOf<Map<String, Any>>()
        var cacheBytes = 0L
        runCatching {
            cacheDir.walkTopDown().filter { it.isFile }.sumOf { it.length() }.let { cacheBytes += it }
        }
        externalCacheDirs.forEach { dir ->
            runCatching {
                dir?.walkTopDown()?.filter { it.isFile }?.sumOf { it.length() }?.let { cacheBytes += it }
            }
        }
        val roots = listOfNotNull(
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS),
        )
        fun walk(dir: File, depth: Int) {
            if (depth > 2) return
            val children = runCatching { dir.listFiles() }.getOrNull() ?: return
            for (f in children) {
                when {
                    f.isDirectory -> walk(f, depth + 1)
                    f.extension.lowercase() in junkExts -> candidates.add(
                        mapOf(
                            "path" to f.absolutePath,
                            "name" to f.name,
                            "size" to f.length(),
                            "modified" to f.lastModified(),
                            "kind" to "junk",
                        ),
                    )
                }
            }
        }
        roots.forEach { runCatching { walk(it, 0) } }
        candidates.sortByDescending { (it["size"] as Long) }
        return mapOf(
            "cacheBytes" to cacheBytes,
            "candidates" to candidates.take(150),
            "supported" to true,
        )
    }

    private fun cleanJunk(): Map<String, Any> {
        var freed = 0L
        var deleted = 0
        cacheDir.listFiles()?.forEach { f ->
            freed += f.length()
            if (f.deleteRecursively()) deleted++
        }
        externalCacheDirs.forEach { dir ->
            dir?.listFiles()?.forEach { f ->
                freed += f.length()
                if (f.deleteRecursively()) deleted++
            }
        }
        val roots = listOfNotNull(
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS),
        )
        val targets = mutableListOf<File>()
        roots.forEach { root ->
            runCatching {
                root.walkTopDown().maxDepth(3)
                    .filter { it.isFile && it.extension.lowercase() in junkExts }
                    .forEach { targets.add(it) }
            }
        }
        for (f in targets) {
            val size = f.length()
            if (f.delete()) {
                freed += size
                deleted++
            }
        }
        return mapOf("freedBytes" to freed, "deletedFiles" to deleted, "supported" to true)
    }

    // ---------------- Riwayat ----------------
    private fun history(): List<Map<String, Any?>> {
        val arr = JSONArray(prefs.getString("history", "[]") ?: "[]")
        val out = mutableListOf<Map<String, Any?>>()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            val m = mutableMapOf<String, Any?>()
            val keys = o.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                m[k] = o.opt(k)
            }
            out.add(m)
        }
        return out
    }

    private fun saveHistory(entry: Map<String, Any?>) {
        val arr = JSONArray(prefs.getString("history", "[]") ?: "[]")
        val o = JSONObject()
        entry.forEach { (k, v) ->
            if (v != null) o.put(k, v)
        }
        arr.put(o)
        while (arr.length() > 20) arr.remove(0)
        prefs.edit().putString("history", arr.toString()).apply()
    }
}

/// Mirror konstanta WifiInfo.SecurityType (API 28+) tanpa import berversi.
object WifiInfoCompat {
    const val SECURITY_TYPE_OPEN = 0
    const val SECURITY_TYPE_WEP = 1
    const val SECURITY_TYPE_PSK = 2
    const val SECURITY_TYPE_EAP = 3
    const val SECURITY_TYPE_WPA3 = 4
    const val SECURITY_TYPE_WPA3_ENTERPRISE = 5
    const val SECURITY_TYPE_OSEN = 6
    const val SECURITY_TYPE_WPA2 = 9
}
