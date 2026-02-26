import 'dart:math' as math;

import 'package:finderly/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Shared pieces of Finderly's look: the violet hero panel, the "nearby"
/// radar rings, map pins and the marigold squiggle under key words.

/// Deep violet gradient used behind hero areas, slightly lighter at night so
/// it still stands out from the dark background.
LinearGradient heroGradient(Brightness brightness) => LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: brightness == Brightness.dark
          ? const [Color(0xFF3A2468), Color(0xFF1F1438)]
          : const [AppColors.ultraviolet, AppColors.ultravioletDeep],
    );

/// Concentric rings that fade outwards from the centre, like a radar
/// sweeping for places nearby.
class RadarPainter extends CustomPainter {
  RadarPainter({
    this.color = AppColors.lilac,
    this.rings = 4,
    this.center = const Alignment(0, 0),
    this.sweep = true,
  });

  final Color color;
  final int rings;
  final Alignment center;
  final bool sweep;

  @override
  void paint(Canvas canvas, Size size) {
    final c = center.alongSize(size);
    final maxR = size.shortestSide * 0.62;
    for (var i = 1; i <= rings; i++) {
      final r = maxR * i / rings;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = color.withValues(alpha: 0.34 - i * 0.06);
      canvas.drawCircle(c, r, paint);
    }
    if (sweep) {
      final rect = Rect.fromCircle(center: c, radius: maxR);
      final shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 0,
        colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.22)],
      ).createShader(rect);
      canvas.drawArc(rect, -math.pi / 2, math.pi / 2, true,
          Paint()..shader = shader);
    }
    // Dotted cross-hairs.
    final dot = Paint()..color = color.withValues(alpha: 0.35);
    for (var x = c.dx - maxR; x <= c.dx + maxR; x += 14) {
      canvas.drawCircle(Offset(x, c.dy), 1, dot);
    }
    for (var y = c.dy - maxR; y <= c.dy + maxR; y += 14) {
      canvas.drawCircle(Offset(c.dx, y), 1, dot);
    }
  }

  @override
  bool shouldRepaint(RadarPainter old) =>
      old.color != color || old.rings != rings || old.center != center;
}

/// A hand-drawn looking marigold underline, used under one word of a
/// headline.
class SquigglePainter extends CustomPainter {
  const SquigglePainter({this.color = AppColors.marigold});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height * 0.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(2, size.height * 0.6);
    const waves = 5;
    final step = (size.width - 4) / waves;
    for (var i = 0; i < waves; i++) {
      final x = 2 + step * i;
      path.quadraticBezierTo(x + step / 2, i.isEven ? 0 : size.height,
          x + step, size.height * 0.6);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(SquigglePainter old) => old.color != color;
}

/// A map pin: a coloured round head with an icon and a pointed tail.
class FinderlyPin extends StatelessWidget {
  const FinderlyPin({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final Color color;
  final double size;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.3,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: size * 0.72,
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: size * 0.42,
                height: size * 0.42,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius:
                      BorderRadius.only(bottomRight: Radius.circular(size * 0.08)),
                ),
              ),
            ),
          ),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: size * 0.07),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: size * 0.3,
                  offset: Offset(0, size * 0.12),
                ),
              ],
            ),
            child: Icon(icon, color: iconColor, size: size * 0.48),
          ),
        ],
      ),
    );
  }
}

/// A small rounded label used for distances and statuses on cards.
class InfoPill extends StatelessWidget {
  const InfoPill({
    super.key,
    required this.label,
    this.icon,
    required this.color,
    this.background,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
