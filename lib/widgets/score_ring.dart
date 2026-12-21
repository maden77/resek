import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';

/// Cincin skor keamanan bergaya dashboard antivirus.
class ScoreRing extends StatelessWidget {
  final int score;
  final double size;
  final String label;
  const ScoreRing({super.key, required this.score, this.size = 190, required this.label});

  Color get color => score >= 85
      ? GuardColors.safe
      : score >= 65
          ? GuardColors.warning
          : GuardColors.danger;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          value: score / 100,
          color: color,
          track: GuardColors.divider,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$score',
                style: const TextStyle(
                    color: GuardColors.textPrimary,
                    fontSize: 44,
                    fontWeight: FontWeight.w800)),
            Text('/100',
                style: const TextStyle(color: GuardColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(label,
                  style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  final Color track;
  _RingPainter({required this.value, required this.color, required this.track});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    const start = -math.pi / 2;
    final sweep = 2 * math.pi * value;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), start, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.color != color;
}
