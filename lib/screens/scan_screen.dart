import 'package:flutter/material.dart';
import '../models/security_models.dart';
import '../services/guard_channel.dart';
import '../services/scan_controller.dart';
import '../theme.dart';
import '../widgets/finding_tile.dart';

class ScanScreen extends StatefulWidget {
  final ScanController controller;
  const ScanScreen({super.key, required this.controller});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  Severity? filter;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final list = filter == null
            ? c.findings
            : c.findings.where((f) => f.severity == filter).toList();
        return Scaffold(
          appBar: AppBar(title: const Text('Pemindaian Keamanan')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            children: [
              if (c.running) _RunningPanel(controller: c) else _SummaryPanel(controller: c),
              const SizedBox(height: 18),
              if (!c.running && c.findings.isNotEmpty) ...[
                _FilterBar(
                  current: filter,
                  counts: {
                    for (final s in Severity.values)
                      s: c.findings.where((f) => f.severity == s).length,
                  },
                  onPick: (s) => setState(() => filter = filter == s ? null : s),
                ),
                const SizedBox(height: 12),
                ...list.map((f) => FindingTile(finding: f)),
                if (list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Tidak ada temuan pada kategori ini.',
                        style: TextStyle(color: GuardColors.textSecondary), textAlign: TextAlign.center),
                  ),
              ],
              if (!c.running && c.storage != null && c.storage!.supported) _StorageCard(report: c.storage!),
              if (!c.running && c.apps.isNotEmpty) _AppsStat(controller: c),
            ],
          ),
        );
      },
    );
  }
}

class _RunningPanel extends StatelessWidget {
  final ScanController controller;
  const _RunningPanel({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
        SizedBox(
          width: 130,
          height: 130,
          child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(value: controller.progress, strokeWidth: 8, color: GuardColors.accent),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text('${(controller.progress * 100).round()}%',
                  style: const TextStyle(color: GuardColors.textPrimary, fontSize: 26, fontWeight: FontWeight.w800)),
              const Text('berjalan', style: TextStyle(color: GuardColors.textSecondary, fontSize: 12)),
            ]),
          ]),
        ),
        const SizedBox(height: 18),
        Text(controller.stage,
            textAlign: TextAlign.center,
            style: const TextStyle(color: GuardColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        const Text('Jangan tutup aplikasi sampai proses selesai.',
            style: TextStyle(color: GuardColors.textSecondary, fontSize: 12.5)),
      ]),
    );
  }
}

class _SummaryPanel extends StatelessWidget {
  final ScanController controller;
  const _SummaryPanel({required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final hasReport = c.lastScan != null;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _Stat(icon: Icons.apps_outlined, label: 'Aplikasi', value: '${c.apps.length}', color: GuardColors.info),
          _Stat(icon: Icons.shield_outlined, label: 'Berisiko', value: '${c.riskyPackages.length}', color: GuardColors.warning),
          _Stat(icon: Icons.gpp_bad_outlined, label: 'Temuan', value: '${c.findings.length}', color: GuardColors.danger),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => c.runScan(),
              style: FilledButton.styleFrom(
                backgroundColor: GuardColors.accent,
                foregroundColor: const Color(0xFF06231F),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(hasReport ? 'Pindai Ulang' : 'Mulai Pemindaian',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
        if (!hasReport)
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Text(
              'Pemindaian memeriksa: keamanan sistem, izin aplikasi, jaringan Wi-Fi/VPN, dan berkas berisiko di penyimpanan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: GuardColors.textSecondary, fontSize: 12.5, height: 1.4),
            ),
          ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _Stat({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Icon(icon, color: color, size: 26),
      const SizedBox(height: 6),
      Text(value, style: const TextStyle(color: GuardColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
      Text(label, style: const TextStyle(color: GuardColors.textSecondary, fontSize: 11.5)),
    ]);
  }
}

class _FilterBar extends StatelessWidget {
  final Severity? current;
  final Map<Severity, int> counts;
  final ValueChanged<Severity> onPick;
  const _FilterBar({required this.current, required this.counts, required this.onPick});

  @override
  Widget build(BuildContext context) {
    const labels = {
      Severity.danger: 'Bahaya',
      Severity.warning: 'Peringatan',
      Severity.info: 'Info',
      Severity.safe: 'Aman',
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final s in Severity.values)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              selected: current == s,
              onSelected: (_) => onPick(s),
              label: Text('${labels[s]} (${counts[s] ?? 0})'),
              labelStyle: TextStyle(
                  color: current == s ? GuardColors.bg : GuardColors.textSecondary, fontSize: 12),
              backgroundColor: GuardColors.cardAlt,
              selectedColor: severityColor(s),
              side: BorderSide.none,
            ),
          ),
      ]),
    );
  }
}

class _StorageCard extends StatelessWidget {
  final StorageReport report;
  const _StorageCard({required this.report});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Pemindaian Berkas',
            style: TextStyle(color: GuardColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        _row('Berkas dipindai', '${report.scannedFiles}'),
        _row('APK terdeteksi', '${report.apks.length}',
            tone: report.apks.isEmpty ? GuardColors.safe : GuardColors.warning),
        _row('Skrip mencurigakan', '${report.scripts.length}',
            tone: report.scripts.isEmpty ? GuardColors.safe : GuardColors.warning),
        _row('Sampah/cache terhitung', formatBytes(report.junkBytes)),
        if (report.apks.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text('Daftar APK:', style: TextStyle(color: GuardColors.textSecondary, fontSize: 12)),
          ...report.apks.take(5).map((a) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('• ${a.name} (${formatBytes(a.sizeBytes)})',
                      style: const TextStyle(color: GuardColors.textSecondary, fontSize: 12)),
                  if (a.hash.isNotEmpty)
                    Text('   SHA-256 ${a.hash.substring(0, 10)}…${a.hash.substring(a.hash.length - 6)}',
                        style: const TextStyle(
                            color: GuardColors.textSecondary, fontSize: 10.5, fontFamily: 'monospace')),
                ]),
              )),
        ],
      ]),
    );
  }

  Widget _row(String k, String v, {Color? tone}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(k, style: const TextStyle(color: GuardColors.textSecondary, fontSize: 13))),
          Text(v, style: TextStyle(color: tone ?? GuardColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      );
}

class _AppsStat extends StatelessWidget {
  final ScanController controller;
  const _AppsStat({required this.controller});

  @override
  Widget build(BuildContext context) {
    final userCount = controller.userApps.length;
    final sysCount = controller.systemApps.length;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        const Icon(Icons.android, color: GuardColors.safe),
        const SizedBox(width: 12),
        Expanded(
          child: Text('$userCount aplikasi pengguna · $sysCount aplikasi sistem dipindai',
              style: const TextStyle(color: GuardColors.textSecondary, fontSize: 13)),
        ),
        Text('${controller.riskyPackages.length} perlu ditinjau',
            style: const TextStyle(color: GuardColors.warning, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
