import 'package:finderly/dashboard/category_bar.dart';
import 'package:finderly/dashboard/filter_sheet.dart';
import 'package:finderly/location/location_picker.dart';
import 'package:finderly/place/place_details.dart';
import 'package:finderly/services/location_service.dart';
import 'package:finderly/state/auth_controller.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/widgets/place_tile.dart';
import 'package:finderly/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// The main list of nearby places.
class ExploreTab extends StatefulWidget {
  const ExploreTab({super.key});

  @override
  State<ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<ExploreTab> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.text = context.read<ExploreController>().filter.query;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final explore = context.watch<ExploreController>();
    final user = context.watch<AuthController>().user;
    final activeFilters = explore.filter.activeCount;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user == null ? 'Hello, explorer' : 'Hello, ${user.firstName}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 2),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => LocationPicker.open(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          explore.usingDeviceLocation
                              ? Icons.my_location_rounded
                              : Icons.place_rounded,
                          color: theme.colorScheme.secondary,
                          size: 22,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            explore.centerLabel,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                        const Icon(Icons.expand_more_rounded),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: explore.setQuery,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search biryani, football, coffee...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _search.clear();
                                explore.setQuery('');
                              },
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Badge(
                  isLabelVisible: activeFilters > 0,
                  label: Text('$activeFilters'),
                  backgroundColor: theme.colorScheme.secondary,
                  textColor: theme.colorScheme.onSecondary,
                  child: IconButton.filledTonal(
                    tooltip: 'Filters',
                    style: IconButton.styleFrom(
                      minimumSize: const Size(54, 54),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => showFilterSheet(context),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ),
              ],
            ),
          ),
          const CategoryBar(),
          const SizedBox(height: 8),
          Expanded(child: _Body(explore: explore)),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.explore});

  final ExploreController explore;

  @override
  Widget build(BuildContext context) {
    switch (explore.status) {
      case ExploreStatus.idle:
      case ExploreStatus.locating:
      case ExploreStatus.loading:
        return const LoadingList();
      case ExploreStatus.error:
        return _ErrorView(explore: explore);
      case ExploreStatus.ready:
        break;
    }

    final results = explore.results;
    if (explore.allResults.isEmpty) {
      return MessageView(
        icon: Icons.travel_explore_rounded,
        title: 'Nothing found nearby',
        message: 'No places in this category within '
            '${Geo.formatDistance(explore.radiusMeters.toDouble())}. '
            'Try a bigger radius or another category.',
        actionLabel: 'Search a wider area',
        onAction: explore.radiusMeters >= 5000
            ? null
            : () => explore.setRadius(ExploreController.radiusOptions
                .firstWhere((r) => r > explore.radiusMeters)),
      );
    }
    if (results.isEmpty) {
      return MessageView(
        icon: Icons.filter_alt_off_rounded,
        title: 'No matches',
        message: 'None of the ${explore.allResults.length} places nearby '
            'match your search and filters.',
        actionLabel: 'Clear filters',
        onAction: () => explore.setFilter(explore.filter.reset()),
      );
    }

    final favorites = context.watch<FavoritesController>();
    return RefreshIndicator(
      onRefresh: explore.refresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: results.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Text(
              '${results.length} places within '
              '${Geo.formatDistance(explore.radiusMeters.toDouble())}',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            );
          }
          final place = results[i - 1];
          return PlaceTile(
            place: place,
            isFavorite: favorites.contains(place),
            onTap: () => PlaceDetails.open(context, place),
            onToggleFavorite: () => favorites.toggle(place),
          );
        },
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.explore});

  final ExploreController explore;

  @override
  Widget build(BuildContext context) {
    final locationIssue = explore.locationError?.issue;
    if (locationIssue != null) {
      final blocked = locationIssue == LocationIssue.deniedForever ||
          locationIssue == LocationIssue.serviceDisabled;
      return MessageView(
        icon: Icons.location_off_rounded,
        tone: Theme.of(context).colorScheme.secondary,
        title: 'Where are you?',
        message: explore.errorMessage,
        actionLabel: blocked ? 'Open settings' : 'Allow location',
        onAction: blocked
            ? () => context.read<LocationService>().openSettings()
            : explore.useMyLocation,
        secondaryLabel: 'Pick an area instead',
        onSecondary: () => LocationPicker.open(context),
      );
    }
    return MessageView(
      icon: Icons.cloud_off_rounded,
      tone: Theme.of(context).colorScheme.error,
      title: 'Could not load places',
      message: explore.errorMessage,
      actionLabel: 'Try again',
      onAction: explore.refresh,
    );
  }
}
