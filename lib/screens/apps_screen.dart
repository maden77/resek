import 'package:flutter/material.dart';
import '../data/permission_rules.dart';
import '../models/security_models.dart';
import '../services/guard_channel.dart';
import '../services/scan_controller.dart';
import '../theme.dart';
import '../widgets/finding_tile.dart';

class AppsScreen extends StatefulWidget {
  final ScanController controller;
  const AppsScreen({super.key, required this.controller});

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  String query = '';
  int filter = 0; // 0 semua, 1 pengguna, 2 sistem

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Aplikasi Terpasang')),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          if (c.apps.isEmpty) {
            return _Empty(controller: c);
          }
          final list = c.apps.where((a) {
            if (filter == 1 && a.systemApp) return false;
            if (filter == 2 && !a.systemApp) return false;
            if (query.isEmpty) return true;
            return a.appName.toLowerCase().contains(query.toLowerCase()) ||
                a.packageName.toLowerCase().contains(query.toLowerCase());
          }).toList()
            ..sort((a, b) => riskOf(c, b).compareTo(riskOf(c, a)));

          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
              child: TextField(
                onChanged: (v) => setState(() => query = v),
                decoration: InputDecoration(
                  hintText: 'Cari aplikasi atau paket…',
                  hintStyle: const TextStyle(color: GuardColors.textSecondary, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: GuardColors.card,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
            Row(children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 18 : 8),
                  child: ChoiceChip(
                    selected: filter == i,
                    onSelected: (_) => setState(() => filter = i),
                    label: Text(['Semua', 'Pengguna', 'Sistem'][i]),
                    labelStyle: TextStyle(color: filter == i ? GuardColors.bg : GuardColors.textSecondary, fontSize: 12),
                    selectedColor: GuardColors.accent,
                    backgroundColor: GuardColors.cardAlt,
                    side: BorderSide.none,
                  ),
                ),
            ]),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                itemCount: list.length,
                itemBuilder: (context, i) => _AppTile(app: list[i], controller: c),
              ),
            ),
          ]);
        },
      ),
    );
  }

  int riskOf(ScanController c, AppInfo a) => c.appRiskScore[a.packageName] ?? 0;
}

class _Empty extends StatelessWidget {
  final ScanController controller;
  const _Empty({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.apps_outlined, size: 56, color: GuardColors.textSecondary),
          const SizedBox(height: 14),
          const Text('Belum ada data aplikasi',
              style: TextStyle(color: GuardColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text(
            'Jalankan pemindaian untuk menganalisis daftar aplikasi dan izin sensitifnya.',
            textAlign: TextAlign.center,
            style: TextStyle(color: GuardColors.textSecondary, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => controller.runScan(),
            icon: const Icon(Icons.shield_rounded),
            label: const Text('Pindai Sekarang'),
            style: FilledButton.styleFrom(backgroundColor: GuardColors.accent, foregroundColor: const Color(0xFF06231F)),
          ),
        ]),
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  final AppInfo app;
  final ScanController controller;
  const _AppTile({required this.app, required this.controller});

  @override
  Widget build(BuildContext context) {
    final risk = controller.appRiskScore[app.packageName] ?? 0;
    final riskyPerms = app.permissions.where((p) {
      final s = severityFromPermission(p);
      return s == Severity.danger || s == Severity.warning;
    }).toList();
    final color = risk >= 3
        ? GuardColors.danger
        : risk >= 1
            ? GuardColors.warning
            : GuardColors.safe;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        onTap: () => _openDetail(context),
        leading: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
          child: Text(
            (app.appName.isEmpty ? app.packageName : app.appName)[0].toUpperCase(),
            style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 18),
          ),
        ),
        title: Text(app.appName.isEmpty ? app.packageName : app.appName,
            style: const TextStyle(color: GuardColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${app.packageName} · v${app.version}${app.systemApp ? ' · Sistem' : ''}',
          style: const TextStyle(color: GuardColors.textSecondary, fontSize: 11.5),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
            child: Text(
              risk >= 3 ? 'Berisiko' : risk >= 1 ? 'Perlu dicek' : 'Aman',
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 4),
          Text('${riskyPerms.length} izin sensitif',
              style: const TextStyle(color: GuardColors.textSecondary, fontSize: 10.5)),
        ]),
      ),
    );
  }

  void _openDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: GuardColors.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (context, scroll) => _DetailSheet(app: app, controller: controller, scroll: scroll),
      ),
    );
  }
}

class _DetailSheet extends StatelessWidget {
  final AppInfo app;
  final ScanController controller;
  final ScrollController scroll;
  const _DetailSheet({required this.app, required this.controller, required this.scroll});

  @override
  Widget build(BuildContext context) {
    final grouped = <Severity, List<String>>{
      Severity.danger: [],
      Severity.warning: [],
      Severity.info: [],
    };
    for (final p in app.permissions) {
      final s = severityFromPermission(p);
      grouped[s]?.add(p);
    }
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Center(
          child: Container(width: 40, height: 4, decoration: BoxDecoration(color: GuardColors.divider, borderRadius: BorderRadius.circular(2))),
        ),
        const SizedBox(height: 14),
        Text(app.appName.isEmpty ? app.packageName : app.appName,
            style: const TextStyle(color: GuardColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
        Text(app.packageName, style: const TextStyle(color: GuardColors.textSecondary, fontSize: 12.5)),
        const SizedBox(height: 6),
        Text('Versi ${app.version} · target SDK ${app.targetSdk}${app.systemApp ? ' · Aplikasi sistem' : ''}',
            style: const TextStyle(color: GuardColors.textSecondary, fontSize: 12)),
        if (app.canInstall) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: GuardColors.danger.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: GuardColors.danger.withValues(alpha: 0.4)),
            ),
            child: const Row(children: [
              Icon(Icons.warning_amber_rounded, color: GuardColors.danger, size: 18),
              SizedBox(width: 10),
              Expanded(
                child: Text('Memiliki izin memasang paket (REQUEST_INSTALL_PACKAGES) — periksa sumber aplikasi.',
                    style: TextStyle(color: GuardColors.danger, fontSize: 12.5, height: 1.35)),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => GuardChannel.instance.openAppSettings(app.packageName),
              icon: const Icon(Icons.settings, size: 18),
              label: const Text('Pengaturan Aplikasi'),
              style: OutlinedButton.styleFrom(
                foregroundColor: GuardColors.accent,
                side: const BorderSide(color: GuardColors.accent),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: app.systemApp
                  ? null
                  : () async {
                      final ok = await GuardChannel.instance.uninstallApp(app.packageName);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(ok ? 'Meminta pencopotan ${app.appName}' : 'Tidak dapat mencopot aplikasi ini')),
                        );
                      }
                    },
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Copot'),
              style: FilledButton.styleFrom(
                backgroundColor: GuardColors.danger.withValues(alpha: 0.2),
                foregroundColor: GuardColors.danger,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 18),
        const Text('Analisis Izin', style: TextStyle(color: GuardColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        if (app.permissions.isEmpty)
          const Text('Tidak ada izin khusus yang diminta.', style: TextStyle(color: GuardColors.textSecondary)),
        ...grouped.entries.expand((e) {
          if (e.value.isEmpty) return [];
          final label = switch (e.key) {
            Severity.danger => 'Berisiko Tinggi',
            Severity.warning => 'Perlu Diperhatikan',
            Severity.info => 'Normal',
            _ => 'Lainnya',
          };
          final color = severityColor(e.key);
          return [
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 6),
              child: Row(children: [
                Icon(severityIcon(e.key), color: color, size: 16),
                const SizedBox(width: 8),
                Text(label, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
              ]),
            ),
            ...e.value.map((p) {
              final rule = ruleFor(p);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: GuardColors.card, borderRadius: BorderRadius.circular(13)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(rule?.groupLabel ?? p.split('.').last,
                      style: const TextStyle(color: GuardColors.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(p, style: const TextStyle(color: GuardColors.textSecondary, fontSize: 10.5, fontFamily: 'monospace')),
                  if (rule != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(rule.reason, style: const TextStyle(color: GuardColors.textSecondary, fontSize: 12, height: 1.35)),
                    ),
                ]),
              );
            }),
          ];
        }),
      ],
    );
  }
}
