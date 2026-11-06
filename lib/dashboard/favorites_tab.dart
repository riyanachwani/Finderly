import 'package:finderly/models/place.dart';
import 'package:finderly/place/place_details.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:finderly/state/recently_viewed.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:finderly/widgets/place_tile.dart';
import 'package:finderly/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Your spots: places you saved, and places you looked at lately, with
/// distances from the current search centre.
class FavoritesTab extends StatefulWidget {
  const FavoritesTab({super.key, this.onExplore});

  /// Switches to the Explore tab from the empty state.
  final VoidCallback? onExplore;

  @override
  State<FavoritesTab> createState() => _FavoritesTabState();
}

class _FavoritesTabState extends State<FavoritesTab> {
  bool _recent = false;

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesController>();
    final recent = context.watch<RecentlyViewed>();
    final center = context.watch<ExploreController>().center;
    List<Place> near(List<Place> list) => [
          for (final p in list) center == null ? p : p.withDistanceFrom(center),
        ];
    final saved = near(favorites.places);
    final viewed = near(recent.places);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          savedCount: saved.length,
          recentCount: viewed.length,
          showingRecent: _recent,
          onSwitch: (r) => setState(() => _recent = r),
        ),
        Expanded(
          child: _recent
              ? _RecentList(
                  places: viewed,
                  onClear: recent.clear,
                  onExplore: widget.onExplore,
                )
              : _SavedList(places: saved, onExplore: widget.onExplore),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.savedCount,
    required this.recentCount,
    required this.showingRecent,
    required this.onSwitch,
  });

  final int savedCount;
  final int recentCount;
  final bool showingRecent;
  final ValueChanged<bool> onSwitch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: heroGradient(theme.brightness),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -30,
            width: 200,
            height: 200,
            child: CustomPaint(
                painter: RadarPainter(rings: 4, sweep: false)),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your spots',
                      style: theme.textTheme.headlineMedium
                          ?.copyWith(color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(
                    'The places you love, and the ones you checked out.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: AppColors.lilac),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        _Segment(
                          label: 'Saved',
                          count: savedCount,
                          icon: Icons.favorite_rounded,
                          selected: !showingRecent,
                          onTap: () => onSwitch(false),
                        ),
                        _Segment(
                          label: 'Recently viewed',
                          count: recentCount,
                          icon: Icons.history_rounded,
                          selected: showingRecent,
                          onTap: () => onSwitch(true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.count,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.ink : Colors.white;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 44,
            decoration: BoxDecoration(
              color: selected ? AppColors.marigold : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '$label · $count',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: fg,
                    ),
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

class _SavedList extends StatelessWidget {
  const _SavedList({required this.places, this.onExplore});

  final List<Place> places;
  final VoidCallback? onExplore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final favorites = context.read<FavoritesController>();
    if (places.isEmpty) {
      return MessageView(
        icon: Icons.favorite_rounded,
        tone: theme.colorScheme.secondary,
        title: 'No saved places yet',
        message: 'Save the cafe you loved or the turf you book every '
            'weekend, and find it here in a tap.',
        actionLabel: onExplore == null ? null : 'Explore nearby',
        onAction: onExplore,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      itemCount: places.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        if (i == 0) {
          return Text('Swipe a place left to remove it.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant));
        }
        final place = places[i - 1];
        return Dismissible(
          key: ValueKey(place.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            decoration: BoxDecoration(
              color: theme.colorScheme.error,
              borderRadius: BorderRadius.circular(22),
            ),
            child:
                const Icon(Icons.delete_outline_rounded, color: Colors.white),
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
    );
  }
}

class _RecentList extends StatelessWidget {
  const _RecentList({
    required this.places,
    required this.onClear,
    this.onExplore,
  });

  final List<Place> places;
  final VoidCallback onClear;
  final VoidCallback? onExplore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final favorites = context.watch<FavoritesController>();
    if (places.isEmpty) {
      return MessageView(
        icon: Icons.history_rounded,
        title: 'Nothing viewed yet',
        message: 'Places you open show up here, so you can find that '
            'spot again without saving it.',
        actionLabel: onExplore == null ? null : 'Explore nearby',
        onAction: onExplore,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      itemCount: places.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        if (i == 0) {
          return Row(
            children: [
              Expanded(
                child: Text('Newest first, kept on this phone',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
              ),
              TextButton(onPressed: onClear, child: const Text('Clear')),
            ],
          );
        }
        final place = places[i - 1];
        return PlaceTile(
          place: place,
          isFavorite: favorites.contains(place),
          onTap: () => PlaceDetails.open(context, place),
          onToggleFavorite: () => favorites.toggle(place),
        );
      },
    );
  }
}
