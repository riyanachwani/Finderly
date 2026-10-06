import 'package:finderly/models/place.dart';
import 'package:finderly/models/place_category.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:finderly/widgets/open_status_pill.dart';
import 'package:flutter/material.dart';

/// Rounded square with a category's icon in its pin colour.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category, this.size = 52});

  final PlaceCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: category.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(category.icon, color: category.color, size: size * 0.5),
    );
  }
}

/// A place in a list: a solid category block, the name, what it is, how far
/// it is and whether it's open, and a save button.
class PlaceTile extends StatelessWidget {
  const PlaceTile({
    super.key,
    required this.place,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
    this.now,
  });

  final Place place;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  /// Time for the open status; now when not given.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final distance = place.distanceMeters;
    final color = place.category.color;
    return Material(
      color: theme.cardTheme.color,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 72,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color, Color.lerp(color, Colors.black, 0.25)!],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(place.category.icon, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      place.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (distance != null)
                          InfoPill(
                            icon: Icons.directions_walk_rounded,
                            label: '${Geo.formatDistance(distance)} · '
                                '${Geo.walkingTime(distance).replaceAll(' walk', '')}',
                            color: theme.colorScheme.primary,
                          ),
                        OpenStatusPill(place: place, now: now),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isFavorite ? 'Remove from saved' : 'Save place',
                onPressed: onToggleFavorite,
                icon: Icon(
                  isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: isFavorite ? theme.colorScheme.secondary : muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
