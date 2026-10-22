import 'package:finderly/models/place.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:finderly/widgets/open_status_pill.dart';
import 'package:flutter/material.dart';

/// The few nearest places as big colour cards that scroll sideways, for a
/// quick "what's right here" before the full list.
class ClosestCarousel extends StatelessWidget {
  const ClosestCarousel({
    super.key,
    required this.places,
    required this.onOpen,
    this.now,
  });

  final List<Place> places;
  final ValueChanged<Place> onOpen;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 168,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: places.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) =>
            _Card(place: places[i], rank: i + 1, onOpen: onOpen, now: now),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.place,
    required this.rank,
    required this.onOpen,
    this.now,
  });

  final Place place;
  final int rank;
  final ValueChanged<Place> onOpen;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final color = place.category.color;
    final distance = place.distanceMeters;
    return SizedBox(
      width: 232,
      child: Material(
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onOpen(place),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color, Color.lerp(color, Colors.black, 0.35)!],
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -18,
                  bottom: -22,
                  child: Icon(place.category.icon,
                      size: 120, color: Colors.white.withValues(alpha: 0.16)),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Text('$rank',
                                style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13)),
                          ),
                          const SizedBox(width: 8),
                          Text(place.category.singular.toUpperCase(),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 11,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w700,
                              )),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        place.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                          height: 1.1,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (distance != null)
                            InfoPill(
                              icon: Icons.near_me_rounded,
                              label: Geo.formatDistance(distance),
                              color: Colors.white,
                              background: Colors.white.withValues(alpha: 0.2),
                            ),
                          OpenStatusPill(place: place, onDark: true, now: now),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
