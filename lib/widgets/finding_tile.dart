import 'package:flutter/material.dart';
import '../models/security_models.dart';
import '../theme.dart';

Color severityColor(Severity s) => switch (s) {
      Severity.safe => GuardColors.safe,
      Severity.warning => GuardColors.warning,
      Severity.danger => GuardColors.danger,
      Severity.info => GuardColors.info,
    };

IconData severityIcon(Severity s) => switch (s) {
      Severity.safe => Icons.verified_outlined,
      Severity.warning => Icons.warning_amber_rounded,
      Severity.danger => Icons.gpp_bad_outlined,
      Severity.info => Icons.info_outline,
    };

IconData sourceIcon(FindingSource s) => switch (s) {
      FindingSource.device => Icons.smartphone_outlined,
      FindingSource.apps => Icons.apps_outlined,
      FindingSource.network => Icons.wifi_outlined,
      FindingSource.storage => Icons.folder_outlined,
    };

class FindingTile extends StatelessWidget {
  final Finding finding;
  const FindingTile({super.key, required this.finding});

  @override
  Widget build(BuildContext context) {
    final c = severityColor(finding.severity);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: GuardColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: c, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(severityIcon(finding.severity), color: c, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(finding.title,
                  style: const TextStyle(
                      color: GuardColors.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700)),
            ),
            Icon(sourceIcon(finding.source), color: GuardColors.textSecondary, size: 18),
          ]),
          const SizedBox(height: 8),
          Text(finding.detail, style: const TextStyle(color: GuardColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.lightbulb_outline, color: GuardColors.accent, size: 15),
            const SizedBox(width: 8),
            Expanded(
              child: Text(finding.suggestion,
                  style: const TextStyle(
                      color: GuardColors.accent, fontSize: 12.5, height: 1.35)),
            ),
          ]),
        ],
      ),
    );
  }
}
