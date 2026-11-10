import 'package:finderly/dashboard/category_tiles.dart';
import 'package:finderly/dashboard/closest_carousel.dart';
import 'package:finderly/dashboard/filter_sheet.dart';
import 'package:finderly/dashboard/nearby_radar.dart';
import 'package:finderly/dashboard/surprise_sheet.dart';
import 'package:finderly/location/location_picker.dart';
import 'package:finderly/place/place_details.dart';
import 'package:finderly/services/location_service.dart';
import 'package:finderly/state/auth_controller.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/utils/greeting.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:finderly/widgets/place_tile.dart';
import 'package:finderly/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Home screen: a violet header with where you are and a radar of what's
/// around, then categories, quick filters, the closest picks and the full
/// list.
class ExploreTab extends StatefulWidget {
  const ExploreTab({super.key, this.onShowMap, this.now});

  /// Switches to the Map tab.
  final VoidCallback? onShowMap;

  /// Fixed time for greetings and open status, for screenshots.
  final DateTime? now;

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
    final explore = context.watch<ExploreController>();
    final now = widget.now;

    return RefreshIndicator(
      onRefresh: explore.refresh,
      edgeOffset: 120,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _Hero(
              explore: explore,
              search: _search,
              onShowMap: widget.onShowMap,
              now: now,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 14)),
          const SliverToBoxAdapter(child: CategoryTiles()),
          SliverToBoxAdapter(child: _QuickActions(explore: explore, now: now)),
          ..._body(context, explore, now),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }

  List<Widget> _body(
      BuildContext context, ExploreController explore, DateTime? now) {
    switch (explore.status) {
      case ExploreStatus.idle:
      case ExploreStatus.locating:
      case ExploreStatus.loading:
        return const [SliverToBoxAdapter(child: LoadingList(count: 4))];
      case ExploreStatus.error:
        return [SliverToBoxAdapter(child: _ErrorView(explore: explore))];
      case ExploreStatus.ready:
        break;
    }

    if (explore.allResults.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: MessageView(
            icon: Icons.radar_rounded,
            title: 'Nothing on the radar',
            message: 'No places in this category within '
                '${Geo.formatDistance(explore.radiusMeters.toDouble())}. '
                'Try a bigger radius or another category.',
            actionLabel: 'Search a wider area',
            onAction: explore.radiusMeters >= 5000
                ? null
                : () => explore.setRadius(ExploreController.radiusOptions
                    .firstWhere((r) => r > explore.radiusMeters)),
          ),
        ),
      ];
    }
    final places = explore.results;
    if (places.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: MessageView(
            icon: Icons.filter_alt_off_rounded,
            title: 'No matches',
            message: 'None of the ${explore.allResults.length} places nearby '
                'match your search and filters.',
            actionLabel: 'Clear filters',
            onAction: () {
              _search.clear();
              explore.setFilter(explore.filter.reset().copyWith(query: ''));
            },
          ),
        ),
      ];
    }

    final favorites = context.watch<FavoritesController>();
    final showPicks = places.length >= 4 && explore.filter.query.isEmpty;
    return [
      if (showPicks) ...[
        const _SectionHeader(
            title: 'Closest picks', subtitle: 'The nearest few, right now'),
        SliverToBoxAdapter(
          child: ClosestCarousel(
            places: places.take(5).toList(),
            onOpen: (p) => PlaceDetails.open(context, p),
            now: now,
          ),
        ),
      ],
      _SectionHeader(
        title: showPicks ? 'Everything nearby' : 'Results',
        subtitle: '${places.length} places · '
            '${explore.filter.sort.label.toLowerCase()}',
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: places.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final place = places[i];
            return PlaceTile(
              place: place,
              now: now,
              isFavorite: favorites.contains(place),
              onTap: () => PlaceDetails.open(context, place),
              onToggleFavorite: () => favorites.toggle(place),
            );
          },
        ),
      ),
    ];
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.explore,
    required this.search,
    this.onShowMap,
    this.now,
  });

  final ExploreController explore;
  final TextEditingController search;
  final VoidCallback? onShowMap;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<AuthController>().user;
    final center = explore.center;
    final ready = explore.status == ExploreStatus.ready;
    final busy = explore.status == ExploreStatus.loading ||
        explore.status == ExploreStatus.locating;
    final count = ready ? explore.results.length : 0;
    final where = [
      if (explore.centerDetail != null) explore.centerDetail!,
      'within ${Geo.formatDistance(explore.radiusMeters.toDouble())}',
    ].join(' · ');

    return Stack(
      children: [
        Positioned.fill(
          bottom: 30,
          child: Container(
            decoration: BoxDecoration(
              gradient: heroGradient(theme.brightness),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(36)),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => LocationPicker.open(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              greetingFor(now ?? DateTime.now(),
                                  name: user?.firstName),
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.lilac),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  explore.usingDeviceLocation
                                      ? Icons.near_me_rounded
                                      : Icons.location_on_rounded,
                                  color: AppColors.marigold,
                                  size: 22,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    explore.centerLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(color: Colors.white),
                                  ),
                                ),
                                const Icon(Icons.keyboard_arrow_down_rounded,
                                    color: Colors.white),
                              ],
                            ),
                            Text(where,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color:
                                        Colors.white.withValues(alpha: 0.7))),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Surprise me',
                      child: Material(
                        color: AppColors.marigold,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: count == 0
                              ? null
                              : () =>
                                  showSurpriseSheet(context, explore.results),
                          child: const Padding(
                            padding: EdgeInsets.all(12),
                            child: Icon(Icons.casino_rounded,
                                color: AppColors.ink),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                // Smaller while there's nothing to plot, so a location
                // problem and its fix are easy to see.
                height: center == null ? 150 : 276,
                child: Padding(
                  padding: const EdgeInsets.only(top: 24, bottom: 4),
                  child: center == null
                      ? CustomPaint(
                          painter: RadarPainter(rings: 3, sweep: busy))
                      : NearbyRadar(
                          center: center,
                          radiusMeters: explore.radiusMeters,
                          places: ready ? explore.results : const [],
                          scanning: busy,
                          onOpen: (p) => PlaceDetails.open(context, p),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 12, 10),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: busy
                            ? AppColors.marigold
                            : ready
                                ? AppColors.success
                                : AppColors.danger,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        busy
                            ? 'Scanning the area...'
                            : ready
                                ? '$count places on the radar'
                                : center == null
                                    ? 'Waiting for a location'
                                    : 'Radar paused',
                        style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (onShowMap != null)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                            foregroundColor: AppColors.marigold),
                        onPressed: onShowMap,
                        icon: const Icon(Icons.map_rounded, size: 18),
                        label: const Text('Open map'),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _SearchBar(controller: search, explore: explore),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller, required this.explore});

  final TextEditingController controller;
  final ExploreController explore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = explore.filter.activeCount;
    return Material(
      elevation: 10,
      shadowColor: AppColors.ultravioletDeep.withValues(alpha: 0.35),
      color: theme.cardTheme.color,
      borderRadius: BorderRadius.circular(22),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: explore.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Biryani, football, filter coffee...',
                prefixIcon: Icon(Icons.search_rounded,
                    color: theme.colorScheme.primary),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                fillColor: Colors.transparent,
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          controller.clear();
                          explore.setQuery('');
                        },
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(6),
            child: Badge(
              isLabelVisible: active > 0,
              label: Text('$active'),
              backgroundColor: AppColors.marigold,
              textColor: AppColors.ink,
              child: IconButton.filled(
                tooltip: 'Filters',
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => showFilterSheet(context),
                icon: const Icon(Icons.tune_rounded),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One-tap filters under the categories.
class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.explore, this.now});

  final ExploreController explore;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final f = explore.filter;
    final walk = f.maxDistanceMeters != null;
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        children: [
          _Toggle(
            label: 'Open now',
            icon: Icons.schedule_rounded,
            color: AppColors.success,
            on: f.onlyOpenNow,
            onTap: () =>
                explore.setFilter(f.copyWith(onlyOpenNow: !f.onlyOpenNow)),
          ),
          _Toggle(
            label: 'Walkable',
            icon: Icons.directions_walk_rounded,
            color: Theme.of(context).colorScheme.primary,
            on: walk,
            onTap: () => explore.setFilter(walk
                ? f.copyWith(clearMaxDistance: true)
                : f.copyWith(maxDistanceMeters: 1000)),
          ),
          _Toggle(
            label: 'Can call',
            icon: Icons.call_rounded,
            color: const Color(0xFF2B7A8C),
            on: f.onlyWithPhone,
            onTap: () =>
                explore.setFilter(f.copyWith(onlyWithPhone: !f.onlyWithPhone)),
          ),
          _Toggle(
            label: 'Surprise me',
            icon: Icons.casino_rounded,
            color: const Color(0xFFE4572E),
            on: false,
            onTap: explore.status == ExploreStatus.ready &&
                    explore.results.isNotEmpty
                ? () => showSurpriseSheet(context, explore.results)
                : null,
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.icon,
    required this.color,
    required this.on,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: on ? color : theme.cardTheme.color,
        shape: StadiumBorder(
          side:
              BorderSide(color: on ? color : theme.colorScheme.outlineVariant),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(on ? Icons.check_rounded : icon,
                    size: 16, color: on ? Colors.white : color),
                const SizedBox(width: 6),
                Text(label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: on ? Colors.white : theme.colorScheme.onSurface,
                    )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      sliver: SliverToBoxAdapter(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(title, style: theme.textTheme.titleLarge),
            ),
            Text(subtitle,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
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
        actionLabel: 'Choose a city or area',
        onAction: () => LocationPicker.open(context),
        secondaryLabel: blocked ? 'Open location settings' : 'Allow location',
        onSecondary: blocked
            ? () => context.read<LocationService>().openSettings()
            : explore.useMyLocation,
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
