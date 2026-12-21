import 'package:flutter/material.dart';
import '../data/permission_rules.dart';
import '../models/security_models.dart';
import '../services/guard_channel.dart';
import '../services/scan_controller.dart';
import '../theme.dart';
import '../widgets/finding_tile.dart';

class SettingsScreen extends StatefulWidget {
  final ScanController controller;
  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool realtime = false;
  bool busy = false;
  bool junkBusy = false;
  List<Map<String, dynamic>> history = [];

  BlockerState blocker = const BlockerState(
      callBlock: false, smsBlock: false, contactPerm: false, smsPerm: false, supported: false);
  List<BlockEvent> blockLog = [];
  JunkReport? junk;
  String? junkMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    realtime = await GuardChannel.instance.getRealtimeState();
    history = await GuardChannel.instance.getHistory();
    blocker = await GuardChannel.instance.getBlockerState();
    blockLog = await GuardChannel.instance.getBlockLog();
    junk = await GuardChannel.instance.getJunkReport();
    if (mounted) setState(() {});
  }

  Future<void> _ensureContactPerm() async {
    if (blocker.contactPerm) return;
    await GuardChannel.instance.requestBlockerPermissions();
    blocker = await GuardChannel.instance.getBlockerState();
  }

  Future<void> _toggleCall(bool v) async {
    setState(() => busy = true);
    if (v) await _ensureContactPerm();
    await GuardChannel.instance.setBlocker(call: v, sms: blocker.smsBlock);
    blocker = await GuardChannel.instance.getBlockerState();
    blockLog = await GuardChannel.instance.getBlockLog();
    busy = false;
    if (mounted) setState(() {});
  }

  Future<void> _toggleSms(bool v) async {
    setState(() => busy = true);
    if (v) await _ensureContactPerm();
    await GuardChannel.instance.setBlocker(call: blocker.callBlock, sms: v);
    blocker = await GuardChannel.instance.getBlockerState();
    blockLog = await GuardChannel.instance.getBlockLog();
    busy = false;
    if (mounted) setState(() {});
  }

  Future<void> _cleanJunk() async {
    setState(() => junkBusy = true);
    final r = await GuardChannel.instance.cleanJunk();
    junk = await GuardChannel.instance.getJunkReport();
    junkMessage = r.deletedFiles > 0
        ? '${r.deletedFiles} berkas dibersihkan · ${formatBytes(r.freedBytes)} ruang dibebaskan'
        : 'Tidak ada sampah yang perlu dihapus pada pemeriksaan ini.';
    junkBusy = false;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan & Privasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          _section('Perlindungan Real-time'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              const Icon(Icons.shield_outlined, color: GuardColors.safe, size: 28),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pantau Instalasi Aplikasi',
                        style: TextStyle(color: GuardColors.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w700)),
                    SizedBox(height: 3),
                    Text('Layanan latar memperingatkan saat aplikasi baru dengan izin sensitif terpasang.',
                        style: TextStyle(color: GuardColors.textSecondary, fontSize: 12, height: 1.35)),
                  ],
                ),
              ),
              Switch(
                value: realtime,
                activeThumbColor: GuardColors.accent,
                onChanged: busy
                    ? null
                    : (v) async {
                        setState(() => busy = true);
                        final ok = await GuardChannel.instance.setRealtime(v);
                        realtime = ok ? v : realtime;
                        busy = false;
                        if (mounted) setState(() {});
                      },
              ),
            ]),
          ),
          const SizedBox(height: 22),
          _section('Blokir Panggilan & SMS Tak Dikenal'),
          _blockerCard(
            icon: Icons.call_outlined,
            title: 'Blokir panggilan nomor tak terdaftar',
            subtitle: 'Panggilan dari nomor yang tidak ada di kontak langsung ditolak (diam, tanpa dering).',
            value: blocker.callBlock,
            onChanged: busy ? null : _toggleCall,
          ),
          const SizedBox(height: 10),
          _blockerCard(
            icon: Icons.sms_outlined,
            title: 'Blokir SMS nomor tak terdaftar',
            subtitle: 'SMS dari nomor asing dicatat dan diperingatkan. Penghapusan penuh SMS hanya saat Garda dijadikan aplikasi SMS default.',
            value: blocker.smsBlock,
            onChanged: busy ? null : _toggleSms,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.settings_phone_outlined, color: GuardColors.info, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    blocker.supported
                        ? 'Agar penyaring panggilan aktif, jadikan Garda sebagai aplikasi Caller ID & Spam di pengaturan sistem.'
                        : 'Fitur blokir panggilan tersedia di Android.',
                    style: const TextStyle(color: GuardColors.textSecondary, fontSize: 12.5, height: 1.35),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => GuardChannel.instance.openCallScreeningSettings(),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('Buka pengaturan Caller ID & Spam'),
              ),
              if (!blocker.contactPerm)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Izin Kontak belum disetujui — nomor penyimpan kontak tidak akan dikenal. Setujui saat diminta.',
                    style: TextStyle(color: GuardColors.warning, fontSize: 11.5, height: 1.35),
                  ),
                ),
            ]),
          ),
          if (blockLog.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Expanded(
                    child: Text('Riwayat yang diblokir',
                        style: TextStyle(color: GuardColors.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700)),
                  ),
                  TextButton(
                    onPressed: () async {
                      await GuardChannel.instance.clearBlockLog();
                      blockLog = await GuardChannel.instance.getBlockLog();
                      if (mounted) setState(() {});
                    },
                    child: const Text('Bersihkan'),
                  ),
                ]),
                ...blockLog.reversed.take(8).map((e) => ListTile(
                      dense: true,
                      leading: Icon(
                        e.type == 'call' ? Icons.call_missed_outgoing : Icons.sms_outlined,
                        color: GuardColors.warning,
                        size: 18,
                      ),
                      title: Text(e.number.isEmpty ? 'Nomor privat' : e.number,
                          style: const TextStyle(color: GuardColors.textPrimary, fontSize: 13)),
                      subtitle: Text('${e.reason} · ${_fmtDate(DateTime.fromMillisecondsSinceEpoch(e.atMs))}',
                          style: const TextStyle(color: GuardColors.textSecondary, fontSize: 11)),
                    )),
              ]),
            ),
          ],
          const SizedBox(height: 22),
          _section('Pembersih Sampah'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.cleaning_services_outlined, color: GuardColors.accent, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Cache & berkas sampah',
                          style: TextStyle(color: GuardColors.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(
                        'Cache aplikasi dibersihkan aman; berkas .tmp/.log/.bak/.crdownload di Unduhan/Dokumen ditampilkan untuk disetujui dihapus.',
                        style: TextStyle(color: GuardColors.textSecondary, fontSize: 11.5, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              _junkRow('Cache Garda Security', junk == null ? '—' : formatBytes(junk!.cacheBytes)),
              _junkRow('Kandidat berkas sampah',
                  junk == null ? '—' : '${junk!.candidates.length} berkas'),
              if (junkMessage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(junkMessage!,
                      style: const TextStyle(color: GuardColors.safe, fontSize: 12.5, fontWeight: FontWeight.w600)),
                ),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: junkBusy ? null : _cleanJunk,
                  style: FilledButton.styleFrom(
                    backgroundColor: GuardColors.accent,
                    foregroundColor: const Color(0xFF06231F),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: junkBusy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF06231F)))
                      : const Icon(Icons.delete_sweep_outlined),
                  label: Text(junkBusy ? 'Membersihkan…' : 'Bersihkan Sekarang',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Catatan: Android membatasi hapus berkas milik aplikasi lain; pembersihan mencakup cache aplikasi ini dan berkas ber-ekstensi sampah di folder publik.',
                style: TextStyle(color: GuardColors.textSecondary, fontSize: 11, height: 1.35),
              ),
            ]),
          ),
          const SizedBox(height: 22),
          _section('Checklist Keamanan'),
          ..._tips.map((t) => _TipRow(tip: t)),
          const SizedBox(height: 22),
          _section('Referensi Izin Sensitif'),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: kPermissionRules.values
                  .map((r) => PermissionRow(rule: r))
                  .toList(),
            ),
          ),
          const SizedBox(height: 22),
          _section('Riwayat Pemindaian'),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(18)),
            child: history.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Belum ada riwayat. Jalankan pemindaian pertama Anda.',
                        style: TextStyle(color: GuardColors.textSecondary, fontSize: 13)),
                  )
                : Column(
                    children: history.reversed.take(10).map((h) {
                      final score = (h['score'] ?? 0) as int;
                      final when = DateTime.fromMillisecondsSinceEpoch(h['at'] ?? 0);
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          score >= 85 ? Icons.verified_outlined : score >= 65 ? Icons.warning_amber : Icons.gpp_bad,
                          color: score >= 85 ? GuardColors.safe : score >= 65 ? GuardColors.warning : GuardColors.danger,
                        ),
                        title: Text('Skor $score/100 · ${h['risky'] ?? 0} aplikasi berisiko',
                            style: const TextStyle(color: GuardColors.textPrimary, fontSize: 13)),
                        subtitle: Text(_fmtDate(when), style: const TextStyle(color: GuardColors.textSecondary, fontSize: 11)),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 22),
          _section('Tentang Garda Security'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: GuardColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: GuardColors.warning.withValues(alpha: 0.35)),
            ),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Versi 1.1.0 (id.garda.garda_security)',
                  style: TextStyle(color: GuardColors.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700)),
              SizedBox(height: 10),
              Text(
                'Garda Security adalah alat audit & keamanan praktis lokal: ia menilai izin aplikasi, status perangkat (root, kunci layar, debug), koneksi jaringan, berkas mencurigakan, serta memblokir panggilan/SMS nomor tak dikenal dan membersihkan sampah.',
                style: TextStyle(color: GuardColors.textSecondary, fontSize: 12.5, height: 1.4),
              ),
              SizedBox(height: 8),
              Text(
                'Keterbatasan: aplikasi ini TIDAK memiliki basis data definisi virus/signature cloud seperti Malwarebytes atau Bitdefender, dan tidak dapat menjamin deteksi malware zero-day. Untuk perlindungan komersial penuh, padukan dengan solusi berbayar dan selalu perbarui OS.',
                style: TextStyle(color: GuardColors.warning, fontSize: 12.5, height: 1.4),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          Center(
            child: TextButton.icon(
              onPressed: () => c.runScan(),
              icon: const Icon(Icons.shield_rounded),
              label: const Text('Pindai Sekarang'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _blockerCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Icon(icon, color: value ? GuardColors.safe : GuardColors.textSecondary, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: GuardColors.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(subtitle, style: const TextStyle(color: GuardColors.textSecondary, fontSize: 11.5, height: 1.35)),
            ],
          ),
        ),
        Switch(value: value, activeThumbColor: GuardColors.accent, onChanged: onChanged),
      ]),
    );
  }

  Widget _junkRow(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(k, style: const TextStyle(color: GuardColors.textSecondary, fontSize: 13))),
          Text(v, style: const TextStyle(color: GuardColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      );

  String _fmtDate(DateTime d) =>
      '${d.day}/${d.month}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t,
            style: const TextStyle(color: GuardColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
      );
}

const List<String> _tips = [
  'Selalu perbarui Android/iOS ke versi terbaru yang tersedia.',
  'Instal aplikasi hanya dari Google Play Store / Apple App Store resmi.',
  'Aktifkan kunci layar: PIN, pola, atau sidik jari.',
  'Aktifkan blokir panggilan/SMS nomor tak dikenal untuk mengurangi penipuan telepon.',
  'Bersihkan cache dan berkas sampah secara berkala agar penyimpanan lega.',
  'Hindari root (Android) atau jailbreak (iOS) kecuali paham risikonya.',
  'Jangan memasang APK dari sumber tidak dikenal; periksa pengaturan > Keamanan.',
  'Gunakan VPN tepercaya saat terhubung ke Wi-Fi publik.',
  'Tinjau izin aplikasi berkala: cabut yang tidak sesuai fungsinya.',
  'Matikan Debug USB (Opsi Pengembang) bila tidak dipakai.',
];

class _TipRow extends StatelessWidget {
  final String tip;
  const _TipRow({required this.tip});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        const Icon(Icons.check_circle_outline, color: GuardColors.safe, size: 18),
        const SizedBox(width: 12),
        Expanded(child: Text(tip, style: const TextStyle(color: GuardColors.textSecondary, fontSize: 12.5, height: 1.35))),
      ]),
    );
  }
}

class PermissionRow extends StatelessWidget {
  final PermissionRule rule;
  const PermissionRow({super.key, required this.rule});

  @override
  Widget build(BuildContext context) {
    final color = severityColor(rule.severity);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: GuardColors.cardAlt,
          title: Text(rule.groupLabel, style: const TextStyle(color: GuardColors.textPrimary)),
          content: Text('${rule.reason}\n\n${rule.permission}',
              style: const TextStyle(color: GuardColors.textSecondary, fontSize: 13)),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        child: Row(children: [
          Icon(severityIcon(rule.severity), color: color, size: 17),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(rule.groupLabel, style: const TextStyle(color: GuardColors.textPrimary, fontSize: 13)),
              Text(rule.reason,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: GuardColors.textSecondary, fontSize: 11)),
            ]),
          ),
          const Icon(Icons.chevron_right, color: GuardColors.textSecondary, size: 18),
        ]),
      ),
    );
  }
}
