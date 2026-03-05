import 'package:finderly/place/place_details.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:finderly/widgets/place_tile.dart';
import 'package:finderly/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Places the person saved, with distances from the current search centre.
class FavoritesTab extends StatelessWidget {
  const FavoritesTab({super.key, this.onExplore});

  /// Switches to the Explore tab from the empty state.
  final VoidCallback? onExplore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final favorites = context.watch<FavoritesController>();
    final center = context.watch<ExploreController>().center;
    final places = [
      for (final p in favorites.places)
        center == null ? p : p.withDistanceFrom(center),
    ];

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text('Saved places', style: theme.textTheme.headlineSmall),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(
              places.isEmpty
                  ? 'Tap the heart on any place to keep it here.'
                  : '${places.length} saved. Swipe a place away to remove it.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: places.isEmpty
                ? MessageView(
                    icon: Icons.favorite_rounded,
                    tone: theme.colorScheme.secondary,
                    title: 'No saved places yet',
                    message:
                        'Save the cafe you loved or the turf you book every '
                        'weekend, and find it here in a tap.',
                    actionLabel: onExplore == null ? null : 'Explore nearby',
                    onAction: onExplore,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: places.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final place = places[i];
                      return Dismissible(
                        key: ValueKey(place.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.error,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(Icons.delete_outline_rounded,
                              color: Colors.white),
                        ),
                        onDismissed: (_) {
                          favorites.remove(place);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(SnackBar(
                              content: Text('Removed ${place.name}'),
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () => favorites.toggle(place),
                              ),
                            ));
                        },
                        child: PlaceTile(
                          place: place,
                          isFavorite: true,
                          onTap: () => PlaceDetails.open(context, place),
                          onToggleFavorite: () => favorites.toggle(place),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
