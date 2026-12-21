import 'package:flutter/material.dart';
import '../models/security_models.dart';
import '../services/scan_controller.dart';
import '../theme.dart';
import '../widgets/finding_tile.dart';
import '../widgets/quick_card.dart';
import '../widgets/score_ring.dart';

class HomeScreen extends StatelessWidget {
  final ScanController controller;
  final void Function(int tab) goToTab;
  const HomeScreen({super.key, required this.controller, required this.goToTab});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final d = controller.device;
        final n = controller.network;
        final s = controller.storage;
        final findings = controller.findings;
        final topRisk = findings.where((f) => f.severity == Severity.danger).toList();
        final topWarn = findings.where((f) => f.severity == Severity.warning).toList();
        final preview = [...topRisk, ...topWarn].take(3).toList();

        return RefreshIndicator(
          color: GuardColors.accent,
          onRefresh: () => controller.runScan(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
            children: [
              _Header(controller: controller),
              const SizedBox(height: 20),
              _ScoreCard(controller: controller),
              const SizedBox(height: 18),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  QuickCard(
                    icon: Icons.apps_outlined,
                    title: 'Aplikasi',
                    subtitle: controller.apps.isEmpty
                        ? 'Belum dipindai'
                        : '${controller.apps.length} aplikasi dipindai',
                    color: GuardColors.info,
                    badge: controller.riskyPackages.isEmpty
                        ? null
                        : '${controller.riskyPackages.length} berisiko',
                    onTap: () => goToTab(2),
                  ),
                  QuickCard(
                    icon: Icons.wifi_outlined,
                    title: 'Jaringan',
                    subtitle: n == null
                        ? 'Belum diperiksa'
                        : '${_netType(n)} · ${_netSec(n)}'
                            '${n.reachable && n.latencyMs > 0 ? ' · ${n.latencyMs} ms' : ''}'
                            '${!n.reachable && n.type != 'none' ? ' · tanpa respons' : ''}',
                    color: n?.vpnActive == true ? GuardColors.safe : GuardColors.accent,
                    badge: n?.vpnActive == true ? 'VPN' : null,
                    onTap: () => goToTab(1),
                  ),
                  QuickCard(
                    icon: Icons.folder_copy_outlined,
                    title: 'Berkas',
                    subtitle: s == null
                        ? 'Belum dipindai'
                        : '${s.apks.length} APK · ${s.scripts.length} skrip',
                    color: GuardColors.warning,
                    badge: (s != null && (s.apks.isNotEmpty || s.scripts.isNotEmpty))
                        ? 'Perlu dicek'
                        : null,
                    onTap: () => goToTab(1),
                  ),
                  QuickCard(
                    icon: Icons.shield_outlined,
                    title: 'Privasi & Tips',
                    subtitle: 'Checklist keamanan & izin sensitif',
                    color: GuardColors.safe,
                    onTap: () => goToTab(3),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              if (preview.isNotEmpty) ...[
                Row(children: [
                  const Text('Temuan Utama', style: TextStyle(color: GuardColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  TextButton(onPressed: () => goToTab(1), child: const Text('Lihat semua')),
                ]),
                const SizedBox(height: 8),
                ...preview.map((f) => FindingTile(finding: f)),
              ],
              if (d != null && d.supported) ...[
                const SizedBox(height: 10),
                _DeviceCard(device: d),
              ],
            ],
          ),
        );
      },
    );
  }

  String _netType(NetworkInfo n) => switch (n.type) {
        'wifi' => 'Wi-Fi',
        'cellular' => 'Seluler',
        'vpn' => 'VPN',
        'none' => 'Offline',
        _ => 'Tidak diketahui',
      };
  String _netSec(NetworkInfo n) => switch (n.security) {
        'open' => 'terbuka',
        'wpa2' => 'WPA2',
        'wpa3' => 'WPA3',
        _ => 'keamanan ?',
      };
}

class _Header extends StatelessWidget {
  final ScanController controller;
  const _Header({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [GuardColors.accent, GuardColors.accentDark]),
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Icon(Icons.shield_rounded, color: Colors.white, size: 28),
      ),
      const SizedBox(width: 14),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Garda Security',
                style: TextStyle(color: GuardColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
            Text('Perlindungan perangkat menyeluruh',
                style: TextStyle(color: GuardColors.textSecondary, fontSize: 12.5)),
          ],
        ),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: GuardColors.card,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.circle,
              size: 9,
              color: controller.score >= 85
                  ? GuardColors.safe
                  : controller.score >= 65
                      ? GuardColors.warning
                      : GuardColors.danger),
          const SizedBox(width: 6),
          Text(controller.statusLabel,
              style: const TextStyle(color: GuardColors.textPrimary, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ),
    ]);
  }
}

class _ScoreCard extends StatelessWidget {
  final ScanController controller;
  const _ScoreCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [GuardColors.card, GuardColors.cardAlt],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(children: [
        ScoreRing(score: controller.score, label: controller.statusLabel, size: 175),
        const SizedBox(height: 16),
        Text('Pemindaian terakhir: ${controller.lastScanText}',
            style: const TextStyle(color: GuardColors.textSecondary, fontSize: 12.5)),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: controller.running ? null : () => controller.runScan(),
            style: FilledButton.styleFrom(
              backgroundColor: GuardColors.accent,
              foregroundColor: const Color(0xFF06231F),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: controller.running
                ? const SizedBox(
                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF06231F)))
                : const Icon(Icons.shield_rounded),
            label: Text(controller.running ? controller.stage : 'Pindai Sekarang',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ]),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final DeviceStatus device;
  const _DeviceCard({required this.device});

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String, Color)>[
      ('Perangkat', '${device.manufacturer} ${device.model}', GuardColors.textPrimary),
      ('Sistem', 'Android ${device.androidVersion} (API ${device.sdkInt})', GuardColors.textPrimary),
      ('Patch keamanan', device.securityPatch.isEmpty ? 'Tidak terbaca' : device.securityPatch, GuardColors.textPrimary),
      ('Kunci layar', device.screenLock ? 'Aktif' : 'Tidak aktif', device.screenLock ? GuardColors.safe : GuardColors.danger),
      ('Akar (root)', device.rooted ? 'Terdeteksi' : 'Aman', device.rooted ? GuardColors.danger : GuardColors.safe),
      ('Debug USB', device.adbEnabled ? 'Aktif' : 'Mati', device.adbEnabled ? GuardColors.warning : GuardColors.safe),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Ringkasan Perangkat',
            style: TextStyle(color: GuardColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        ...rows.map((r) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                Expanded(child: Text(r.$1, style: const TextStyle(color: GuardColors.textSecondary, fontSize: 13))),
                Text(r.$2, style: TextStyle(color: r.$3, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            )),
      ]),
    );
  }
}
