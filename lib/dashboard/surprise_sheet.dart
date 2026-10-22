import 'dart:math' as math;

import 'package:finderly/models/place.dart';
import 'package:finderly/place/place_details.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:finderly/widgets/open_status_pill.dart';
import 'package:flutter/material.dart';

/// Picks a place for someone who can't decide, preferring ones that are
/// open now, and never the same one twice in a row.
Place? pickSurprise(List<Place> places, {Place? not, math.Random? random, DateTime? now}) {
  if (places.isEmpty) return null;
  final rng = random ?? math.Random();
  var pool = places.where((p) => p != not).toList();
  if (pool.isEmpty) pool = places;
  final open = pool.where((p) => p.openStatus(now)?.isOpen == true).toList();
  if (open.isNotEmpty && rng.nextDouble() < 0.7) pool = open;
  return pool[rng.nextInt(pool.length)];
}

/// "Can't decide?" sheet: shows one random nearby place with a spin again
/// button.
Future<void> showSurpriseSheet(BuildContext context, List<Place> places) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => _SurpriseSheet(places: places),
  );
}

class _SurpriseSheet extends StatefulWidget {
  const _SurpriseSheet({required this.places});

  final List<Place> places;

  @override
  State<_SurpriseSheet> createState() => _SurpriseSheetState();
}

class _SurpriseSheetState extends State<_SurpriseSheet> {
  late Place _place = pickSurprise(widget.places)!;
  int _spins = 0;

  void _spin() => setState(() {
        _place = pickSurprise(widget.places, not: _place)!;
        _spins++;
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _place.category.color;
    final distance = _place.distanceMeters;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Can\'t decide? How about...',
                style: theme.textTheme.titleLarge),
            const SizedBox(height: 14),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, a) => RotationTransition(
                turns: Tween(begin: -0.03, end: 0.0).animate(a),
                child: ScaleTransition(scale: a, child: child),
              ),
              child: Container(
                key: ValueKey('${_place.id}-$_spins'),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color, Color.lerp(color, Colors.black, 0.35)!],
                  ),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_place.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(_place.name,
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontWeight: FontWeight.w700,
                                fontSize: 26,
                                height: 1.1,
                                color: Colors.white,
                              )),
                          const SizedBox(height: 12),
                          Wrap(spacing: 6, runSpacing: 6, children: [
                            if (distance != null)
                              InfoPill(
                                icon: Icons.directions_walk_rounded,
                                label: '${Geo.formatDistance(distance)} · '
                                    '${Geo.walkingTime(distance)}',
                                color: Colors.white,
                                background:
                                    Colors.white.withValues(alpha: 0.2),
                              ),
                            OpenStatusPill(place: _place, onDark: true),
                          ]),
                        ],
                      ),
                    ),
                    Icon(_place.category.icon,
                        size: 64, color: Colors.white.withValues(alpha: 0.9)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.places.length > 1 ? _spin : null,
                    icon: const Icon(Icons.casino_rounded),
                    label: const Text('Spin again'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.marigold,
                      foregroundColor: AppColors.ink,
                    ),
                    onPressed: () {
                      final place = _place;
                      Navigator.pop(context);
                      PlaceDetails.open(context, place);
                    },
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Let\'s go'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
