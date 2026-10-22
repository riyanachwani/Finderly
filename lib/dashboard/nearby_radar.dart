import 'dart:math' as math;

import 'package:finderly/models/place.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:flutter/material.dart';

/// Where a place sits on the radar: its offset from the centre as a share of
/// the search radius, east and south positive (screen directions).
Offset radarOffset(GeoPoint center, GeoPoint point, int radiusMeters) {
  double signed(GeoPoint other, double sign) =>
      Geo.distanceMeters(center, other) * sign;
  final east = signed(GeoPoint(center.latitude, point.longitude),
      point.longitude >= center.longitude ? 1 : -1);
  final south = signed(GeoPoint(point.latitude, center.longitude),
      point.latitude >= center.latitude ? -1 : 1);
  var offset = Offset(east, south) / radiusMeters.toDouble();
  if (offset.distance > 1) offset = offset / offset.distance;
  return offset;
}

/// Steps the radar can zoom to, in metres.
const radarSteps = [250, 500, 750, 1000, 1500, 2000, 3000, 5000];

/// How many metres the radar's outer ring stands for: just past the
/// farthest place shown, on a round step, so pins spread out instead of
/// bunching in the middle. Never more than the search radius.
int radarScaleMeters(Iterable<double> distances, int radiusMeters) {
  if (distances.isEmpty) return radiusMeters;
  final farthest = distances.reduce(math.max) * 1.1;
  for (final step in radarSteps) {
    if (step >= radiusMeters) break;
    if (farthest <= step) return step;
  }
  return radiusMeters;
}

/// A radar view of the search: you in the middle, rings at a third, two
/// thirds and the full radius, and each nearby place as a pin in its real
/// direction and at its real distance. Works without map tiles, so it shows
/// up instantly and offline.
class NearbyRadar extends StatefulWidget {
  const NearbyRadar({
    super.key,
    required this.center,
    required this.radiusMeters,
    required this.places,
    required this.onOpen,
    this.maxPins = 18,
    this.scanning = false,
  });

  final GeoPoint center;
  final int radiusMeters;
  final List<Place> places;
  final ValueChanged<Place> onOpen;
  final int maxPins;

  /// Sweep the beam while a search is running.
  final bool scanning;

  @override
  State<NearbyRadar> createState() => _NearbyRadarState();
}

class _NearbyRadarState extends State<NearbyRadar>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200))
    ..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.places.take(widget.maxPins).toList().reversed;
    final scale = radarScaleMeters(
      [for (final p in shown) Geo.distanceMeters(widget.center, p.location)],
      widget.radiusMeters,
    );
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      final c = size.center(Offset.zero);
      final r = math.min(size.width, size.height) / 2 - 22;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) => CustomPaint(
                painter: _RingsPainter(
                  radius: r,
                  radiusMeters: scale,
                  sweep: widget.scanning ? _pulse.value : null,
                ),
              ),
            ),
          ),
          // You, with a pulse.
          Positioned(
            left: c.dx - 30,
            top: c.dy - 30,
            width: 60,
            height: 60,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) => CustomPaint(
                painter: _PulsePainter(_pulse.value),
                child: Center(
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.marigold,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                  ),
                ),
              ),
            ),
          ),
          for (final p in shown)
            _pin(
                p,
                c +
                    radarOffset(
                            widget.center, p.location, scale) *
                        r),
        ],
      );
    });
  }

  Widget _pin(Place place, Offset at) {
    const size = 30.0;
    return Positioned(
      left: at.dx - size / 2,
      top: at.dy - size * 1.3,
      child: Semantics(
        button: true,
        label: '${place.name}, '
            '${Geo.formatDistance(place.distanceMeters ?? 0)} away',
        child: GestureDetector(
          onTap: () => widget.onOpen(place),
          child: FinderlyPin(
              icon: place.category.icon,
              color: place.category.color,
              size: size),
        ),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter({required this.radius, required this.radiusMeters, this.sweep});

  final double radius;
  final int radiusMeters;
  final double? sweep;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 1; i <= 3; i++) {
      ring.color = AppColors.lilac.withValues(alpha: 0.18 + i * 0.06);
      canvas.drawCircle(c, radius * i / 3, ring);
      final label = TextPainter(
        text: TextSpan(
          text: Geo.formatDistance(radiusMeters * i / 3),
          style: TextStyle(
            fontFamily: 'WorkSans',
            color: AppColors.lilac.withValues(alpha: 0.8),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      // Just inside the bottom of each ring.
      final pos = c + Offset(0, radius * i / 3);
      label.paint(canvas, pos + Offset(-label.width / 2, -label.height - 1));
    }
    // Compass ticks.
    final tick = Paint()
      ..color = AppColors.lilac.withValues(alpha: 0.4)
      ..strokeWidth = 1.2;
    for (var a = 0; a < 4; a++) {
      final dir = Offset(math.cos(a * math.pi / 2), math.sin(a * math.pi / 2));
      canvas.drawLine(c + dir * (radius - 6), c + dir * (radius + 6), tick);
    }
    final n = TextPainter(
      text: const TextSpan(
        text: 'N',
        style: TextStyle(
            fontFamily: 'Outfit',
            color: AppColors.marigold,
            fontSize: 11,
            fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    n.paint(canvas, c + Offset(-n.width / 2, -radius - 22));

    if (sweep != null) {
      final rect = Rect.fromCircle(center: c, radius: radius);
      final start = sweep! * 2 * math.pi - math.pi / 2;
      canvas.drawArc(
        rect,
        start,
        math.pi / 3,
        true,
        Paint()
          ..shader = SweepGradient(
            startAngle: start,
            endAngle: start + math.pi / 3,
            colors: [
              AppColors.marigold.withValues(alpha: 0),
              AppColors.marigold.withValues(alpha: 0.3),
            ],
            transform: GradientRotation(start),
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.radius != radius ||
      old.radiusMeters != radiusMeters ||
      old.sweep != sweep;
}

class _PulsePainter extends CustomPainter {
  _PulsePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      9 + 21 * t,
      Paint()..color = AppColors.marigold.withValues(alpha: 0.45 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.t != t;
}
